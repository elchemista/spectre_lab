defmodule Mix.Tasks.SpectreLab.Doctor do
  @moduledoc "Runs read-only Spectre Lab diagnostics in text or JSON form."

  use Mix.Task

  alias Spectre.Lab.Doctor
  alias Spectre.Lab.Doctor.Report

  @shortdoc "Check Spectre Lab and Ledger Stack contracts"
  @switches [format: :string, strict: :boolean]

  @impl Mix.Task
  @doc false
  @spec run([String.t()]) :: :ok | no_return()
  def run(argv) do
    Mix.Task.run("app.config")
    {opts, args, invalid} = OptionParser.parse(argv, strict: @switches)
    if args != [] or invalid != [], do: fail("invalid_arguments", "invalid arguments")
    Mix.Tasks.SpectreLab.Gen.Support.reject_duplicate_options!(opts)

    format = format!(opts[:format] || "text")

    report =
      case Doctor.run() do
        {:ok, report} -> report
        {:error, _reason} -> fail("invalid_options", "invalid doctor options")
      end

    Mix.shell().info(Report.format(report, format))
    enforce!(report, opts[:strict] == true)
    :ok
  end

  defp format!("text"), do: :text
  defp format!("json"), do: :json
  defp format!(_format), do: fail("invalid_format", "expected --format text or json")

  defp enforce!(report, strict?) do
    unless Report.acceptable?(report, strict: strict?) do
      code = if report.summary.errors == 0 and strict?, do: "strict_failed", else: "failed"
      fail(code, "checks did not pass")
    end
  end

  @spec fail(String.t(), String.t()) :: no_return()
  defp fail(code, message), do: Mix.raise("[spectre_lab_doctor_#{code}] #{message}")
end
