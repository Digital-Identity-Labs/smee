defmodule Smee.XMLProcessor.HTTP do

  @moduledoc false

  use Smee.XMLProcessor.XMLProcessorBackend, id: :http, status: :experimental

  #require Logger

  alias Smee.SysCfg
  alias Smee.Utils

  @impl true
  def tidy(xml, opts) do
    with {:ok, opts} <- sanitize_opts(opts),
         {:ok, url} <- service_url(opts) do
      http_post(url, "/tidy", xml)
    end
  end

  @impl true
  def well_formed(xml, opts) do
    with {:ok, opts} <- sanitize_opts(opts),
         {:ok, url} <- service_url(opts) do
      case http_post(url, "/well_formed", xml) do
        {:ok, _} -> {:ok, xml}
        {:error, msg} -> {:error, msg}
      end
    end
  end

  @impl true
  def validate(xml, opts) do
    with {:ok, opts} <- sanitize_opts(opts),
         {:ok, url} <- service_url(opts) do
      case http_post(url, "/validate", xml) do
        {:ok, _} -> {:ok, xml}
        {:error, msg} -> {:error, msg}
      end
    end
  end

  @impl true
  def verify(xml, certificates, opts) do
    with {:ok, opts} <- sanitize_opts(opts),
         {:ok, url} <- service_url(opts) do

      case http_post(url, "/assets", certificates) do
        {:ok, cert_id} ->
          cert_id = String.trim(cert_id)
          path = "/verify/" <> cert_id
          case http_post(url, path, xml) do
            {:ok, _} -> {:ok, xml}
            {:error, msg} -> {:error, msg}
          end
        {:error, msg} -> {:error, msg}
      end

    end
  end

  ## Does not support params yet because I've painted myself into a corner
  @impl true
  def transform(xml, stylesheet, _params, opts) do
    with {:ok, opts} <- sanitize_opts(opts),
         {:ok, url} <- service_url(opts) do
      case http_post(url, "/assets", stylesheet) do
        {:ok, xslt_id} ->
          xslt_id = String.trim(xslt_id)
          path = "/transform/" <> xslt_id
          http_post(url, path, xml)
        {:error, msg} -> {:error, msg}
      end
    end
  end

  @impl true
  def list_ids(xml, opts) do
    with {:ok, opts} <- sanitize_opts(opts),
         {:ok, url} <- service_url(opts) do
      case http_post(url, "/list_ids", xml) do
        {:ok, list_data} -> {:ok, Jason.decode!(list_data)}
        {:error, msg} -> {:error, msg}
      end
    end
  end

  @impl true
  def extract_entity(xml, entity_id, opts) do
    with {:ok, opts} <- sanitize_opts(opts),
         {:ok, url} <- service_url(opts) do
      entity_id = URI.encode_www_form(entity_id)
      path = "/extract_entity/" <> entity_id
      http_post(url, path, xml)
    end
  end

  ####################

  @spec sanitize_opts(opts :: keyword()) :: {:ok, keyword()}
  def sanitize_opts(opts) do
    {:ok, Keyword.drop(opts, [:backend])}
  end

  @spec service_url(opts :: keyword()) :: {:ok, binary()}
  def service_url(opts \\ []) do
    url = opts[:service_url] || SysCfg.xml_service_url()
    {:ok, url}
  end

  def http_post(base_url, path, data, _opts \\ []) do
    case req(base_url)
         |> Req.post(url: path, body: data) do
      {:ok, %{status: 200, body: body}} -> {:ok, body}
      {:ok, %{status: 400, body: body}} -> {:error, body}
      _ -> {:error, "Failed to get response from server at #{base_url}!"}
    end
  end

  def req(url) do
    Req.new(
      base_url: url,
      headers: %{
        "accept-charset" => "utf-8"
      },
      max_redirects: 1,
      user_agent: Utils.http_agent_name(),
      max_retries: 2,
      retry_delay: 200,
      compressed: true
    )
  end

end
