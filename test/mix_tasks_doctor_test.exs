defmodule SpectreLab.MixTasksDoctorTest do
  use ExUnit.Case, async: false

  alias Mix.Tasks.SpectreLab.Doctor

  setup do
    shell = Mix.shell()
    Mix.shell(Mix.Shell.Process)
    on_exit(fn -> Mix.shell(shell) end)
  end

  test "reports the installed Stack in text and JSON" do
    assert :ok = Doctor.run([])
    assert_received {:mix_shell, :info, [text]}
    assert text =~ "Spectre Lab doctor"
    assert :ok = Doctor.run(["--format", "json"])
    assert_received {:mix_shell, :info, [json]}
    assert %{"summary" => %{"errors" => 0}, "checks" => checks} = Jason.decode!(json)
    assert Enum.any?(checks, &(&1["id"] == "lab.stack"))
  end

  test "rejects invalid arguments without exposing their values" do
    for args <- [["private-path"], ["--format", "private-format"], ["--bundle", "private-path"]] do
      error = assert_raise Mix.Error, fn -> Doctor.run(args) end
      refute Exception.message(error) =~ "private"
    end
  end
end
