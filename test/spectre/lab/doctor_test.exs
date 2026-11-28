defmodule SpectreLab.DoctorTest do
  use ExUnit.Case, async: false

  alias Spectre.Lab.Doctor
  alias Spectre.Lab.Doctor.Report

  test "checks the installed package versions and Stack contracts" do
    assert {:ok, report} = Doctor.run()
    assert report.spectre_version == Spectre.version()
    assert report.ledger_version == Spectre.Ledger.version()
    assert report.lab_version == Spectre.Lab.version()

    assert Enum.map(report.checks, &{&1.id, &1.status}) ==
             [{"lab.versions", :ok}, {"lab.stack", :ok}]

    assert report.summary.total == report.core.summary.total + 2
  end

  test "returns a stable closed option contract" do
    assert {:error, :invalid_lab_doctor_options} = Doctor.run(:invalid)
    assert {:error, :invalid_lab_doctor_options} = Doctor.run([:not_a_keyword])
    assert {:error, :duplicate_lab_doctor_options} = Doctor.run(core: [], core: [])
    assert {:error, :unknown_lab_doctor_options} = Doctor.run(backend: :memory)
    assert {:error, :unknown_lab_doctor_options} = Doctor.run(bundle: %{secret: true})
    assert {:error, :invalid_lab_doctor_core_options} = Doctor.run(core: :invalid)

    assert {:error, :invalid_lab_doctor_core_options} =
             Doctor.run(core: [unknown_core_option: true])
  end

  test "formats stable text and JSON reports and applies strict acceptance" do
    assert Doctor.contract_version() == 1
    assert {:ok, report} = Doctor.run()
    assert Report.acceptable?(report)
    assert Report.acceptable?(report, strict: true)

    assert Report.format(report, :text) =~ "Spectre Lab doctor 0.1.0: ok"
    assert {:ok, json} = report |> Report.format(:json) |> Jason.decode()
    assert json["contract_version"] == 1
    assert json["core"]["spectre_version"] == Spectre.version()
    assert json["summary"]["errors"] == 0

    warning = %{report | summary: %{report.summary | warnings: 1}}
    assert Report.acceptable?(warning)
    refute Report.acceptable?(warning, strict: true)
  end

  test "text output includes the core checks that contribute to its summary" do
    assert {:ok, report} = Doctor.run(core: [packages: []])
    assert report.status == :error
    assert report.summary.errors > 0

    text = Report.format(report, :text)
    assert text =~ "packages.compatibility"
    assert text =~ "packages_empty"
  end

  test "report conversion recursively permits data and redacts runtime values" do
    assert {:ok, report} = Doctor.run()

    custom_check = %{
      id: "lab.redaction",
      status: :warning,
      code: :redaction_observed,
      summary: "redaction observed",
      details: %{
        "list" => [1, self()],
        {1, 2} => %URI{scheme: "private"},
        atom: :portable
      }
    }

    mapped = Report.to_map(%{report | checks: [custom_check]})
    [check] = mapped.checks
    assert check.details["atom"] == "portable"
    assert check.details["list"] == [1, "<redacted>"]
    assert check.details["redacted_key"] == "<redacted>"
    assert Report.format(report) =~ "Spectre Lab doctor"
  end
end
