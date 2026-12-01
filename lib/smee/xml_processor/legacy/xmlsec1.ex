defmodule Smee.XMLProcessor.Legacy.Xmlsec1 do
  use Memoize

  @moduledoc false
  
  alias Smee.SysCfg

  @base_command ~w(verify --enabled-key-data rsa --id-attr:ID urn:oasis:names:tc:SAML:2.0:metadata:EntitiesDescriptor)

  @doc false
  @spec verify(xml :: binary(), cert_file :: binary(), opts :: keyword()) :: {:ok, binary} | {:error, binary()}
  def verify(xml, cert_file, _opts \\ []) do
    
    command = build_command(xml, cert_file)

    case Rambo.run("xmlsec1", command, in: xml, log: false) do
      {:ok, %Rambo{status: 0, out: _out}} -> {:ok, true}
      {:error, %Rambo{status: status, err: err}} -> {:error, parse_error(status, err)}
      _other -> {:error, "Unknown xmlsec1 error has occurred. Command was: #{debug_command(command)}"}
    end
  end

  @doc false
  @spec build_command(xml :: binary(), cert_file :: binary()) :: list()
  defp build_command(_xml, cert_file) do
    @base_command ++
      version_dependent_options() ++
      [
        "--pubkey-cert-pem",
        cert_file,
        "/dev/stdin"
      ]
  end

  @doc false
  @spec debug_command(command :: list()) :: binary()
  defp debug_command(command) do
    Enum.join(command, " ")
  end

  @doc false
  @spec parse_error(status :: integer(), err :: binary()) :: binary()
  defp parse_error(status, err) do
    type =
      case status do
        1 -> "Verification failed"
        _ -> "Unknown xmlsec1 error"
      end

    "#{type}: #{err}"
  end

  @doc false
  @spec version_dependent_options() :: list(binary())
  defp version_dependent_options do
    if new_opts?() do
      ["--lax-key-search"]
    else
      []
    end
  end

  @doc false
  @spec new_opts?() :: boolean()
  defmemop new_opts? do
    cond do
      String.upcase(System.get_env("SMEE_XMLSEC1_NEW", "FALSE")) == "TRUE" -> true
      SysCfg.xmlsec1_modern?() -> true
      command_is_modern?() -> true
      true -> false
    end
  end

  @doc false
  @spec command_is_modern?() :: boolean()
  defp command_is_modern? do
    output =
      case Rambo.run("xmlsec1", "version", log: false) do
        {:ok, %Rambo{status: 0, out: output}} -> output
        {:ok, %Rambo{status: 1, out: output}} -> output
        _ -> "Unknown error"
      end

    case Regex.run(~r/.*(\d+)[.](\d+)[.](\d+)/, output) do
      nil -> false
      [_, major, minor, _patch] -> version_check(major, minor)
      _ -> false
    end
  end

  @doc false
  @spec version_check(major :: integer() | binary(), minor :: integer() | binary()) :: boolean()
  defp version_check(major, minor) when is_binary(major) or is_binary(minor) do
    version_check(String.to_integer("#{major}"), String.to_integer("#{minor}"))
  end

  defp version_check(major, minor) do
    cond do
      major == 1 && minor >= 3 -> true
      major > 1 -> true
      true -> false
    end
  end
end
