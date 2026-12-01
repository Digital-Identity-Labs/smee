defmodule Smee.XMLProcessor.LibXMLTools.Xsltproc do
  
  @moduledoc false

  @base_command ~w(xsltproc --nowrite)

  @doc false
  @spec transform(
          xml :: binary(),
          stylesheet :: binary(),
          params :: keyword(),
          options :: keyword()
        ) :: {:ok, binary()} | {:error, binary()}
  def transform(xml, stylesheet, params \\ [], _options \\ []) do

    {:ok, stylesheet_file} = Briefly.create()
    {:ok, xml_file} = Briefly.create()
    
    {:ok, fh} = File.open(stylesheet_file, [:write, :utf8])
    IO.write(fh, stylesheet)
    File.close(fh)
    
    {:ok, fh} = File.open(xml_file, [:write, :utf8])
    IO.write(fh, xml)
    File.close(fh)
    
    command = build_command(xml_file, stylesheet_file, params)

    try do
     
      case Forcola.run(command, timeout_ms: 60_000) do
        {:ok, %Forcola.Result{status: 0, stdout: xml_out}} -> {:ok, xml_out}
        {:ok, %Forcola.Result{status: code, stderr: err}} -> {:error, parse_error(code, err)}
        {:error, {:timeout, %Forcola.Result{stdout: _partial}}} ->
          {:error, "Timeout while calling xsltproc because task took over 60 seconds!"}
        {:error, {:spawn, reason}} ->
          {:error, {:spawn, reason}}
        _ ->
          {:error, "Unknown xsltproc error has occurred. Command was: #{Enum.join(command, " ")}"}
      end
      
    rescue
      e -> {:error, "Unknown XSLT exception has occurred #{Exception.message(e)}"}
    end
  end

  ################################################################################

  @doc false
  @spec build_command(xml_file :: binary(), stylesheet_file :: binary(), params :: keyword()) :: list()
  defp build_command(xml_file, stylesheet_file, params) do
    @base_command ++ format_params(params) ++ [stylesheet_file, xml_file] 
  end

  @doc false
  @spec format_params(params :: keyword()) :: list()
  defp format_params([]) do
    []
  end

  defp format_params(params) do
    params
    |> Enum.map(fn {k, v} -> ["--stringparam", "#{k}", "#{v}"] end)
    |> List.flatten()
  end

  #  @spec debug_command(command :: list()) :: binary()
  #  defp debug_command(command) do
  #    Enum.join(command, " ")
  #  end

  @doc false
  # credo:disable-for-this-file Credo.Check.Refactor.CyclomaticComplexity
  @spec parse_error(status :: integer(), err :: binary()) :: binary()
  defp parse_error(status, err) do
    type =
      case status do
        1 -> "No argument"
        2 -> "Too many parameters"
        3 -> "Unknown option"
        4 -> "Failed to parse the stylesheet"
        5 -> "Error in the stylesheet"
        6 -> "Error in one of the documents"
        7 -> "Unsupported xsl:output method"
        8 -> "String parameter contains both quote and double-quotes"
        9 -> "Internal Processing error"
        10 -> "Processing was stopped by a terminating message"
        11 -> "Could not write the result to the output file"
        _ -> "Unknown error"
      end

    "#{type}: #{err}"
  end

end