defmodule SpectreLab.MixProject do
  use Mix.Project

  @version "0.1.0"
  @source_url "https://github.com/elchemista/spectre_lab"

  def project do
    [
      app: :spectre_lab,
      name: "Spectre Lab",
      version: @version,
      elixir: "~> 1.19",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      test_coverage: [summary: [threshold: 90]],
      test_ignore_filters: [&String.starts_with?(&1, "test/support/")],
      description: "AgentServer inspection and testing tools for Spectre.",
      package: package(),
      docs: docs(),
      dialyzer: [plt_add_apps: [:mix, :ex_unit]],
      source_url: @source_url,
      homepage_url: @source_url
    ]
  end

  def application do
    [extra_applications: [:logger, :crypto]]
  end

  defp deps do
    [
      spectre_dep(),
      ledger_dep(),
      {:jason, "~> 1.4"},
      {:ex_doc, "~> 0.40.3", only: :dev, runtime: false},
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:dialyxir, "~> 1.4", only: [:dev, :test], runtime: false}
    ]
  end

  defp spectre_dep do
    dependency(:spectre, "SPECTRE_PATH", "~> 0.5.0")
  end

  defp ledger_dep do
    dependency(:spectre_ledger, "SPECTRE_LEDGER_PATH",
      github: "elchemista/spectre_ledger",
      ref: "763b776115f33e75bb4aa52f19cf0e01e1a3b630"
    )
  end

  defp dependency(name, env, source) do
    case System.get_env(env) do
      path when is_binary(path) and path != "" ->
        {name, [path: Path.expand(path, __DIR__), override: true]}

      _unset ->
        {name, source}
    end
  end

  defp package do
    [
      name: "spectre_lab",
      maintainers: ["elchemista"],
      files: ~w(lib priv docs mix.exs .formatter.exs README.md CHANGELOG.md SECURITY.md LICENSE),
      licenses: ["Apache-2.0"],
      links: %{
        "Documentation" => "#{@source_url}/tree/main/docs",
        "GitHub" => @source_url,
        "Changelog" => "#{@source_url}/blob/#{@version}/CHANGELOG.md"
      }
    ]
  end

  defp docs do
    [
      assets: %{"docs/assets" => "docs/assets"},
      main: "readme",
      source_ref: @version,
      extras: [
        "README.md",
        "docs/SPECTRE_0_4.md",
        "docs/MIGRATING_TO_0_4.md",
        "docs/ARCHIVE_PLAYBACK.md",
        "CHANGELOG.md",
        "SECURITY.md",
        "docs/ARCHITECTURE.md",
        "docs/PUBLIC_API.md",
        "docs/TESTING.md"
      ]
    ]
  end
end
