defmodule Smee.XMLProcessor.Uppsala.Native do

  @moduledoc false
  
  ##
  version = Mix.Project.config()[:version]
  
  use RustlerPrecompiled,
      otp_app: :smee,
      crate: "uppsala_xml_processor",
      base_url: "https://github.com/Digital-Identity-Labs/smee/releases/download/v#{version}",
      version: version,
      force_build: System.get_env("UPPSALA_BUILD") in ["1", "true", "TRUE"]
  
  ## When the NIF is loaded these functions will be overloaded with native equivalents
  @doc false
  def well_formed(_string), do: :erlang.nif_error(:nif_not_loaded)
  @doc false
  def tidy(_xml), do: :erlang.nif_error(:nif_not_loaded)
  @doc false
  def validate(_xml, _schema), do: :erlang.nif_error(:nif_not_loaded)
  @doc false
  def validate(_xml, _schema, _schema_base_path), do: :erlang.nif_error(:nif_not_loaded)
  @doc false
  def verify(_xml, _cert), do: :erlang.nif_error(:nif_not_loaded)
  @doc false
  def transform(_xml, _xslt), do: :erlang.nif_error(:nif_not_loaded)
  @doc false
  def transform(_xml, _xslt, _params), do: :erlang.nif_error(:nif_not_loaded)
  @doc false
  def list_ids(_xml), do: :erlang.nif_error(:nif_not_loaded)
  @doc false
  def extract_entities(_xml, _entity_id), do: :erlang.nif_error(:nif_not_loaded)

end
