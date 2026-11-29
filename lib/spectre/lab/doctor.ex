defmodule Spectre.Lab.Doctor do
  @moduledoc "Checks installed Spectre versions and the Lab and Ledger Stack contracts."

  alias Spectre.Doctor, as: CoreDoctor
  alias Spectre.Lab
  alias Spectre.Lab.Doctor.Report
  alias Spectre.Ledger
  alias Spectre.Stack.Conformance, as: StackConformance
  alias Spectre.Stack.Installable
  alias Spectre.Stack.Package

  @contract_version 1
  @options [:core]
  @doc "Runs composed core, version, and Stack diagnostics."
  @spec run(keyword()) :: {:ok, Report.t()} | {:error, term()}
  def run(opts \\ []) do
    with :ok <- options(opts),
         {:ok, core} <- core_report(Keyword.get(opts, :core, [])) do
      checks = [
        safe("lab.versions", &versions_check/0),
        safe("lab.stack", &stack_check/0)
      ]

      {:ok, report(core, checks)}
    end
  end

  @doc "Returns the stable Lab Doctor report contract version."
  @spec contract_version() :: 1
  def contract_version, do: @contract_version

  defp options(opts) when is_list(opts) do
    if Keyword.keyword?(opts) do
      keys = Keyword.keys(opts)

      cond do
        length(keys) != length(Enum.uniq(keys)) ->
          {:error, :duplicate_lab_doctor_options}

        Enum.any?(keys, &(&1 not in @options)) ->
          {:error, :unknown_lab_doctor_options}

        not core_options?(Keyword.get(opts, :core, [])) ->
          {:error, :invalid_lab_doctor_core_options}

        true ->
          :ok
      end
    else
      {:error, :invalid_lab_doctor_options}
    end
  end

  defp options(_opts), do: {:error, :invalid_lab_doctor_options}

  defp core_options?(opts), do: is_list(opts) and Keyword.keyword?(opts)

  defp core_report(opts) do
    case CoreDoctor.run(opts) do
      {:ok, report} -> {:ok, report}
      {:error, _reason} -> {:error, :invalid_lab_doctor_core_options}
    end
  rescue
    _exception -> {:error, :lab_core_doctor_exception}
  catch
    _kind, _reason -> {:error, :lab_core_doctor_failure}
  end

  defp versions_check do
    with {:ok, lab_package} <- Installable.verify(Lab),
         {:ok, ledger_package} <- Installable.verify(Ledger),
         true <- lab_package.version == Lab.version(),
         true <- ledger_package.version == Ledger.version(),
         true <- Package.compatible?(lab_package, Spectre.version()),
         true <- version_matches?(Ledger.version(), "~> 0.1.0"),
         true <- version_matches?(Lab.version(), "~> 0.1.0"),
         true <- application_version_matches?(:spectre_lab, Lab.version()) do
      check(:ok, "lab.versions", :lab_versions_compatible, %{
        spectre_version: Spectre.version(),
        ledger_version: Ledger.version(),
        lab_version: Lab.version()
      })
    else
      _invalid -> check(:error, "lab.versions", :lab_versions_incompatible)
    end
  end

  defp version_matches?(version, requirement) do
    match?({:ok, _parsed}, Version.parse(version)) and Version.match?(version, requirement)
  end

  defp application_version_matches?(application, expected) do
    case Application.spec(application, :vsn) do
      nil -> true
      version when is_binary(version) -> version == expected
      version when is_list(version) -> List.to_string(version) == expected
      _invalid -> false
    end
  end

  defp stack_check do
    case StackConformance.run([Ledger, Lab]) do
      {:ok, result} ->
        check(:ok, "lab.stack", :lab_stack_compatible, %{
          contract_version: result.contract_version,
          package_count: result.package_count,
          digest: result.stack_digest
        })

      {:error, _reason} ->
        check(:error, "lab.stack", :lab_stack_incompatible)
    end
  end

  defp check(status, id, code, details \\ %{}) do
    summary = code |> Atom.to_string() |> String.replace("_", " ")
    %{id: id, status: status, code: code, summary: summary, details: details}
  end

  defp safe(id, callback) do
    case callback.() do
      %{id: ^id, status: status, code: code, summary: summary, details: details} = result
      when status in [:ok, :warning, :error, :skipped] and is_atom(code) and
             is_binary(summary) and is_map(details) ->
        result

      _invalid ->
        check(:error, id, :lab_doctor_check_invalid)
    end
  rescue
    _exception -> check(:error, id, :lab_doctor_check_exception)
  catch
    _kind, _reason -> check(:error, id, :lab_doctor_check_failure)
  end

  defp report(core, checks) do
    local_counts = Enum.frequencies_by(checks, & &1.status)
    summary = merge_summary(core.summary, local_counts, length(checks))

    status =
      cond do
        summary.errors > 0 -> :error
        summary.warnings > 0 -> :warning
        true -> :ok
      end

    %Report{
      contract_version: @contract_version,
      lab_version: Lab.version(),
      ledger_version: Ledger.version(),
      spectre_version: Spectre.version(),
      status: status,
      core: core,
      checks: checks,
      summary: summary
    }
  end

  defp merge_summary(core, local, local_total) do
    %{
      total: core.total + local_total,
      passed: core.passed + (local[:ok] || 0),
      warnings: core.warnings + (local[:warning] || 0),
      errors: core.errors + (local[:error] || 0),
      skipped: core.skipped + (local[:skipped] || 0)
    }
  end
end
