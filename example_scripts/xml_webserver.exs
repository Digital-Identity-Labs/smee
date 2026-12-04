#!/usr/bin/env elixir
Mix.install([:bandit, {:smee, path: "./"}])

defmodule Router do

  alias Smee.XMLProcessor

  use Plug.Router

  plug Plug.Logger
  plug :match
  plug :dispatch

  get "/" do
    send_resp(
      conn,
      200,
      """
      ## A simple Smee XML Processor HTTP service
      
      XML processing endpoints are at:
      
        /tidy
        /well_formed
        /validate
        /list_ids
        /extract_entity/:entity_id

      POST raw XML in the body of the HTTP request with a content type of text/xml.
      URL encode the entityID of the requested entity and pass as a path component.

      This is for testing and demonstration purposes only!

      """
    )
  end

  post "/tidy" do
    {:ok, xml, conn} = Plug.Conn.read_body(conn, length: 200_000_000)
    case XMLProcessor.tidy(xml) do
      {:ok, tidy_xml} -> send_resp(conn, 200, tidy_xml)
      {:error, msg} -> send_resp(conn, 400, msg)
    end
  end

  post "/well_formed" do
    {:ok, xml, conn} = Plug.Conn.read_body(conn, length: 200_000_000)
    case XMLProcessor.well_formed(xml) do
      {:ok, _} -> send_resp(conn, 200, "OK")
      {:error, msg} -> send_resp(conn, 400, msg)
    end
  end

  post "/validate" do
    {:ok, xml, conn} = Plug.Conn.read_body(conn, length: 200_000_000)
    case XMLProcessor.validate(xml) do
      {:ok, _} -> send_resp(conn, 200, "OK")
      {:error, msg} -> send_resp(conn, 400, msg)
    end
  end

  post "/assets" do
    {:ok, asset_data, conn} = Plug.Conn.read_body(conn, length: 200_000_000)
    name = AssetUtils.write_asset!(asset_data)
    send_resp(conn, 200, name)
  end

  post "/verify/:asset_name" do
    {:ok, xml, conn} = Plug.Conn.read_body(conn, length: 200_000_000)
    cert = AssetUtils.asset_filepath(asset_name)
    case XMLProcessor.verify(xml, cert) do
      {:ok, _} -> send_resp(conn, 200, "OK")
      {:error, msg} -> send_resp(conn, 400, msg)
    end
  end

  post "/sign" do
    send_resp(conn, 501, "Not Implemented")
  end

  post "/transform/:asset_name" do
    {:ok, xml, conn} = Plug.Conn.read_body(conn, length: 200_000_000)
    
    ## TODO: fix after making input of certs and xslt consistent later
    #xslt = AssetUtils.asset_filepath(asset_name)
    xslt = AssetUtils.read_asset!(asset_name)
    case XMLProcessor.transform(xml, xslt, []) do
      {:ok, xml} -> send_resp(conn, 200, xml)
      {:error, msg} -> send_resp(conn, 400, msg)
    end

  end

  post "/list_ids" do
    {:ok, xml, conn} = Plug.Conn.read_body(conn, length: 200_000_000)
    ids = XMLProcessor.list_ids_compat(xml)
    send_resp(conn, 200, Jason.encode!(ids))
  end

  post "/extract_entity/:entity_id" do
    {:ok, xml, conn} = Plug.Conn.read_body(conn, length: 200_000_000)

    case XMLProcessor.extract_entity(xml, entity_id) do
      {:ok, nil} -> send_resp(conn, 404, "Entity cannot be found")
      {:ok, entity_xml} -> send_resp(conn, 200, entity_xml)
      {:error, msg} -> send_resp(conn, 200, msg)
    end
  end

  match _ do
    send_resp(conn, 404, "not found")
  end

end

defmodule AssetUtils do

  alias Smee.Utils

  def write_asset!(asset_data) do
    name = Utils.sha1(asset_data)
    File.write!(asset_filepath(name), asset_data)
    name
  end

  def read_asset!(asset_name) do
    filename = asset_filepath(asset_name)
    File.read!(filename)
  end

  def asset_filepath(nil) do
    raise "Empty asset!"
  end

  def asset_filepath(asset_name) do
    base_path = Path.join(System.tmp_dir!(), "smee_example_webserver")
    File.mkdir_p(base_path)
    Path.join(base_path, Utils.sha1(asset_name))
  end

end

require Logger
webserver = {Bandit, plug: Router, scheme: :http, port: 8080}
{:ok, _} = Supervisor.start_link([webserver], strategy: :one_for_one)
Logger.info("XML Processing Webserver is now running on localhost:8080 (just as a demo!)")
Process.sleep(:infinity)
