defmodule Smee.MixProject do
  use Mix.Project

  @version "0.8.2"

  def project do
    [
      app: :smee,
      version: @version,
      elixir: "~> 1.19",
      description:
        "SAML Metadata Extractor, Etc: A library for processing large collections of SAML metadata",
      package: package(),
      name: "Smee",
      source_url: "https://github.com/Digital-Identity-Labs/smee",
      build_embedded: Mix.env() == :prod,
      start_permanent: Mix.env() == :prod,
      test_coverage: [
        tool: ExCoveralls
      ],
      cli: cli(),
      docs: [
        main: "readme",
        logo: "logo.png",
        extras: ["README.md", "LICENSE", "CHANGELOG.md", "CODE_OF_CONDUCT.md"]
      ],
      deps: deps(),
      # Needed until issue fixed in Rambo
      compilers: Mix.compilers() ++ [:rambo],
      elixirc_paths: elixirc_paths(Mix.env())
    ]
  end

  # Run "mix help compile.app" to learn about applications.
  def application do
    [
      extra_applications: [:logger]
    ]
  end

  # Run "mix help deps" to learn about dependencies.
  defp deps do
    [
      {:req, "~> 0.6"},
      {:sweet_xml, "~> 0.7"},
      {:rambo, "~> 0.3"},
      {:forcola, "~> 0.12.1"},
      {:briefly, "~> 0.5"},
      # {:easy_ssl, "~> 1.3"},
      {:xmerl_xml_indent, "~> 0.2.0"},
      {:xmlixer, "~> 0.1.1"},
      {:castore, ">= 1.0.5"},
      {:memoize, "~> 1.4"},
      {:jason, "~> 1.4"},
      {:csv, "~> 3.2"},
      {:zarex, "~> 1.0"},
      {:iteraptor, "~> 1.15"},
      {:rustler, ">= 0.0.0", optional: true},
      {:rustler_precompiled, "~> 0.10"},

      {:apex, "~> 1.2", only: [:dev, :test], runtime: false},
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:excoveralls, "~> 0.18", only: [:dev, :test]},
      {:benchee, "~> 1.3", only: [:dev, :test]},
      {:ex_doc, "~> 0.40"},
      {:dialyxir, "~> 1.4", only: [:dev], runtime: false},
      {:doctor, "~> 0.21", only: :dev, runtime: false},
      {:ex_json_schema, "~> 0.10", only: :test, runtime: false},
      {:json_comparator, "~> 1.0", only: :test, runtime: false},
      {:mdex, "~> 0.13.2"},
    ]
  end

  def cli do
    [
      preferred_envs: [
        coveralls: :test,
        "coveralls.detail": :test,
        "coveralls.post": :test,
        "coveralls.html": :test
      ]
    ]
  end

  defp package() do
    [
      files: [
        "lib",
        "priv/xml_schema",
        "priv/xslt",
        "logo.png",
        "README.md",
        "LICENSE",
        "CHANGELOG.md",
        "native/uppsala_xml_processor/.cargo",
        "native/uppsala_xml_processor/src",
        "native/uppsala_xml_processor/Cargo*",
        "checksum-*.exs",
        "mix.exs"],
      licenses: ["Apache-2.0"],
      links: %{
        "GitHub" => "https://github.com/Digital-Identity-Labs/smee"
      }
    ]
  end

  # Specifies which paths to compile per environment.
  defp elixirc_paths(:test), do: ["lib", "test/support/shared_tests", "priv"]
  defp elixirc_paths(_), do: ["lib", "priv"]
end
