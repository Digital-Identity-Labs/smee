defmodule SmeeXMLProcessorTest do
  use ExUnit.Case, async: false

  alias Smee.XMLProcessor
  alias Smee.Resources

  @invalid_metadata_file "test/support/static/bad.xml"
  @valid_metadata_file "test/support/static/aggregate.xml"
  @valid_single_metadata_file "test/support/static/indiid.xml"
  @valid_metadata_xml File.read!(@valid_metadata_file)
  @invalid_metadata_xml File.read!(@invalid_metadata_file)
  @valid_single_metadata_xml File.read!(@valid_single_metadata_file)

  @ukamf_cert_file "test/support/static/ukfederation.pem"
  @tampered_xml File.read!("test/support/static/tampered.xml")
  @bad_cert_file "test/support/static/broken.pem"

  @base_schema File.read!(Resources.saml_metadata_xml_schema_file())
  @schema_dir Resources.saml_metadata_xml_schema_dir()

  @adfs_single_md File.read!("test/support/static/adfs.xml")
  @adfs_xslt_stylesheet File.read!("priv/xslt/strip_adfs_idp.xsl")
  @vu_xslt_stylesheet File.read!("test/support/static/valid_until.xsl")

  @now DateTime.utc_now()
  @xml_now DateTime.to_iso8601(@now)

  @entity_s File.read!(Application.app_dir(:smee, "priv/xslt/extract_entity.xsl"))
  @list_ids_s File.read!(Application.app_dir(:smee, "priv/xslt/list_ids.xsl"))

  describe "id/1" do

    test "returns the id of the default backend when no options are passed" do
      assert :uppsala = XMLProcessor.id()
    end

    test "returns the id of the specified backend when a backend alias is set in options" do
      assert :libxml_tools = XMLProcessor.id(backend: :libxml_tools)
    end

    test "returns the id of the specified backend when a backend module is set in options" do
      assert :libxml_tools = XMLProcessor.id(backend: Smee.XMLProcessor.LibXMLTools)
    end

  end

  describe "tools/1" do

    test "returns a list of commandline tools required by the default backend" do

      assert [] = XMLProcessor.tools()

    end

    test "returns a list of commandline tools required by the specified backend" do
      assert ["xmllint", "xsltproc", "xmlsec1"] = XMLProcessor.tools(backend: :libxml_tools)
    end

  end

  describe "status/1" do

    test "returns the support status of the default backend if no options are passed" do
      assert :supported = XMLProcessor.status()
    end

    test "returns the support status of the specified backend if options are passed" do
      assert :deprecated = XMLProcessor.status(backend: :legacy)
    end

  end

  describe "information/1" do

    test "returns a friendly summary of the default backend if no options are passed" do
      assert "Active XML Processing Backend: uppsala [supported]" = XMLProcessor.information()
    end

    test "returns a friendly summary of the specified backend if options are passed" do
      assert "Active XML Processing Backend: libxml_tools [supported]" = XMLProcessor.information(
               backend: :libxml_tools
             )
    end

  end


  describe "tools_status/1" do

    test "returns a map of tool names and whether or not they are supported, for the default backend" do
      assert %{} = XMLProcessor.tools_status()
    end

    test "returns a map of tool names and whether or not they are supported, for the specified backend" do
      assert %{"xmllint" => true, "xmlsec1" => true, "xsltproc" => true} = XMLProcessor.tools_status(
               backend: :libxml_tools
             )
    end

  end


  describe "tools_ok?/1" do

    test "returns true if the default backend has all tools available" do
      assert XMLProcessor.tools_ok?()
    end

    test "returns true if the specified backend has all tools available" do
      assert XMLProcessor.tools_ok?(backend: :libxml_tools)
    end

    #    test "returns false if the specified backend has any tool missing" do
    #      refute XMLProcessor.tools_ok?(backend: :need_to_mock_this_todo)
    #    end

  end


  describe "tidy/2" do

    test "returns tidied XML if passed valid XML" do

      {:ok, text} = XMLProcessor.tidy(
        @valid_metadata_xml
      )

      assert {:ok, "<?xml version=\"1.0\" encoding=\"UTF-8\"?>" <> _} = XMLProcessor.tidy(
               @valid_metadata_xml
             )
    end

    test "returns an error if XML if invalid" do
      assert {:error, _error_will_vary} = XMLProcessor.tidy(@invalid_metadata_xml)
    end

  end

  describe "well_formed/2" do

    test "returns the same XML if passed valid XML" do
      assert {:ok, @valid_metadata_xml} = XMLProcessor.well_formed(
               @valid_metadata_xml
             )
    end

    test "returns an error if XML if invalid" do
      assert {:error, _error_will_vary} = XMLProcessor.well_formed(@invalid_metadata_xml)
    end

  end


  describe "well_formed?/2" do

    test "returns true if passed valid XML" do
      assert XMLProcessor.well_formed?(@valid_metadata_xml)
    end

    test "returns false if XML if invalid" do
      refute XMLProcessor.well_formed?(@invalid_metadata_xml)
    end

  end

  describe "validate/2" do

    test "returns an :ok tuple with validated XML if the XML is actually valid" do
      assert {:ok, _xml} = XMLProcessor.validate(@valid_metadata_xml)
    end

    test "returns an :error tuple with message if XML is invalid" do
      assert {:error, _error_will_vary} = XMLProcessor.validate(@invalid_metadata_xml)
    end

    test "returns an :ok tuple for single entity XML" do
      assert {:ok, _xml} = XMLProcessor.validate(@valid_single_metadata_xml)
    end

    test "returns an :ok tuple for large and live UKAMF metadata" do
      ukamf_xml = File.read!("test/support/dynamic/ukfederation-metadata.xml")
      assert {:ok, _xml} = XMLProcessor.validate(ukamf_xml)
    end

  end


  describe "validate!/2" do

    test "returns the validated XML if the XML is actually valid" do
      assert "<?xml version=\"1.0\" encoding=\"UTF-8\"?>" <> _ = XMLProcessor.validate!(@valid_metadata_xml)
    end

    test "raises an exception if XML is invalid" do

      assert_raise(
        RuntimeError,
        fn -> XMLProcessor.validate!(@invalid_metadata_xml) end
      )

    end

    test "returns an xml for single entity XML" do
      assert "<?xml version=\"1.0\" encoding=\"UTF-8\"?>" <> _ = XMLProcessor.validate!(@valid_single_metadata_xml)
    end

    test "returns XML for large and live UKAMF metadata" do
      ukamf_xml = File.read!("test/support/dynamic/ukfederation-metadata.xml")
      assert "<?xml version=\"1.0\"" <> _ = XMLProcessor.validate!(ukamf_xml)
    end

  end

  describe "valid?/2" do

    test "returns true if the XML is actually valid" do
      assert xml = XMLProcessor.valid?(@valid_metadata_xml)
    end

    test "returns false if XML is invalid" do
      refute XMLProcessor.valid?(@invalid_metadata_xml)
    end

    test "returns true for valid single entity XML" do
      assert XMLProcessor.valid?(@valid_single_metadata_xml)
    end

    test "returns true for large and live UKAMF metadata" do
      ukamf_xml = File.read!("test/support/dynamic/ukfederation-metadata.xml")
      assert XMLProcessor.valid?(ukamf_xml)
    end

  end


  describe "verify/3" do

    test "returns an :ok tuple if the metadata is correctly verified using the appropriate certificate filename" do
      ukamf_xml = File.read!("test/support/dynamic/ukfederation-metadata.xml")
      assert {:ok, "<?xml version=\"1.0\"" <> _} = XMLProcessor.verify(ukamf_xml, @ukamf_cert_file)
    end

    test "returns an :error tuple if the metadata has been tempered with" do
      assert {:error, _error_will_vary} = XMLProcessor.verify(@tampered_xml, @ukamf_cert_file)
    end

    test "returns an :error tuple if certificate is nonsense" do
      assert {:error, _error_will_vary} = XMLProcessor.verify(@tampered_xml, @bad_cert_file)
    end

  end

  describe "verify!/3" do

    test "returns XML if the metadata is correctly verified using the appropriate certificate filename" do
      ukamf_xml = File.read!("test/support/dynamic/ukfederation-metadata.xml")
      assert "<?xml version=\"1.0\"" <> _ = XMLProcessor.verify!(ukamf_xml, @ukamf_cert_file)
    end

    test "raises an exception if the metadata has been tempered with" do

      assert_raise(
        RuntimeError,
        fn -> XMLProcessor.verify!(@tampered_xml, @ukamf_cert_file) end
      )

    end

    test "raises an exception if the certificate is nonsense" do

      assert_raise(
        RuntimeError,
        fn -> XMLProcessor.verify!(@tampered_xml, @bad_cert_file) end
      )

    end

  end

  describe "verify?/3" do

    test "returns true if the metadata is correctly verified using the appropriate certificate filename" do
      ukamf_xml = File.read!("test/support/dynamic/ukfederation-metadata.xml")
      assert XMLProcessor.verify?(ukamf_xml, @ukamf_cert_file)
    end

    test "returns false if the metadata has been tempered with" do
      refute XMLProcessor.verify?(@tampered_xml, @ukamf_cert_file)
    end

    test "returns false if certificate is nonsense" do
      refute = XMLProcessor.verify?(@tampered_xml, @bad_cert_file)
    end


  end

  #  describe "sign/3" do
  #
  #
  #  end


  describe "transform/4" do

    test "returns XML with validUntil value updated, when passed a date as a string param" do
      {:ok, updated_xml} = XMLProcessor.transform(@valid_metadata_xml, @vu_xslt_stylesheet, validUntil: @xml_now)
      assert String.contains?(updated_xml, "validUntil=\"#{@xml_now}\">")
    end

    test "returns entity xml when passed an entityID (tested using the extract entity xslt)" do
      ukamf_xml = File.read!("test/support/dynamic/ukfederation-metadata.xml")
      {:ok, entity} = XMLProcessor.transform(ukamf_xml, @entity_s, entityID: "https://indiid.net/idp/shibboleth")
      assert %{uri: "https://indiid.net/idp/shibboleth"} = Smee.Entity.new(entity)
    end

    test "Can also return plain text" do
      ukamf_xml = File.read!("test/support/dynamic/ukfederation-metadata.xml")
      {:ok, "https://idp2.iay.org.uk/idp/shibboleth urn:mace:ac.uk:sdss.ac.uk:provider:identity:dur.ac.uk" <> _} =
        XMLProcessor.transform(ukamf_xml, @list_ids_s)
    end

    test "returns an :error tuple with message if XML is invalid" do
      assert {:error, _message} = XMLProcessor.transform(@invalid_metadata_xml, @adfs_xslt_stylesheet, [])
    end

    test "returns an :error tuple with message if XSLT is bad" do
      assert {:error, _message} = XMLProcessor.transform(@adfs_single_md, "VERY BAD XSLT", [])
    end

  end


  describe "transform!/4" do

    test "returns xml in an :ok tuple with the XML validUntil value updated, when passed a date as a string param" do
      updated_xml = XMLProcessor.transform!(@valid_metadata_xml, @vu_xslt_stylesheet, validUntil: @xml_now)
      assert String.contains?(updated_xml, "validUntil=\"#{@xml_now}\">")
    end

    test "returns xml in an :ok tuple when passed an entityID (tested using the extract entity xslt)" do
      ukamf_xml = File.read!("test/support/dynamic/ukfederation-metadata.xml")
      entity = XMLProcessor.transform!(ukamf_xml, @entity_s, entityID: "https://indiid.net/idp/shibboleth")
      assert %{uri: "https://indiid.net/idp/shibboleth"} = Smee.Entity.new(entity)
    end

    test "Can also return plain text" do
      ukamf_xml = File.read!("test/support/dynamic/ukfederation-metadata.xml")
      "https://idp2.iay.org.uk/idp/shibboleth urn:mace:ac.uk:sdss.ac.uk:provider:identity:dur.ac.uk" <> _ =
        XMLProcessor.transform!(ukamf_xml, @list_ids_s)
    end

    test "raises exception if XML is invalid" do
      assert_raise(
        RuntimeError,
        fn -> XMLProcessor.transform!(@invalid_metadata_xml, @adfs_xslt_stylesheet, []) end
      )
    end

    test "raises exception if XSLT is bad" do

      assert_raise(
        RuntimeError,
        fn -> XMLProcessor.transform!(@adfs_single_md, "VERY BAD XSLT", []) end
      )
    end

  end

  describe "list_ids/2" do

    test "returns a list of all entity IDs in the metadata, in an :ok tuple" do
      ukamf_xml = File.read!("test/support/dynamic/ukfederation-metadata.xml")
      {
        :ok,
        ["https://idp2.iay.org.uk/idp/shibboleth", "urn:mace:ac.uk:sdss.ac.uk:provider:identity:dur.ac.uk" | _]
      } =
        XMLProcessor.list_ids(ukamf_xml)
    end

    test "returns an :error tuple if passed bad XML" do
      {:error, _error_will_vary} = XMLProcessor.list_ids(
        "This is definitely not XML"
      )
    end

  end
  
  describe "list_ids!/2" do

    test "returns a list of all entity IDs in the metadata" do
      ukamf_xml = File.read!("test/support/dynamic/ukfederation-metadata.xml")

      ["https://idp2.iay.org.uk/idp/shibboleth", "urn:mace:ac.uk:sdss.ac.uk:provider:identity:dur.ac.uk" | _] =
        XMLProcessor.list_ids!(ukamf_xml)
    end

    test "raises an exception if passed bad XML" do

      assert_raise(
        RuntimeError,
        fn -> XMLProcessor.list_ids!(
                "This is definitely not XML"
              )
        end
      )

    end

  end
  
  describe "list_ids_compat/2" do

    test "returns a list of all entity IDs in the metadata" do
      ukamf_xml = File.read!("test/support/dynamic/ukfederation-metadata.xml")

      ["https://idp2.iay.org.uk/idp/shibboleth", "urn:mace:ac.uk:sdss.ac.uk:provider:identity:dur.ac.uk" | _] =
        XMLProcessor.list_ids_compat(ukamf_xml)
    end

    test "returns an empty list if passed bad XML" do

      assert [] = XMLProcessor.list_ids_compat(
               "This is definitely not XML"
             )

    end

  end
  
  describe "extract_entity/3" do


    test "returns a an entity descriptor XML fragment if present in the aggregate, in an :ok tuple" do
      ukamf_xml = File.read!("test/support/dynamic/ukfederation-metadata.xml")
      {:ok, entity} = XMLProcessor.extract_entity(ukamf_xml, "https://indiid.net/idp/shibboleth")
      assert %{uri: "https://indiid.net/idp/shibboleth"} = Smee.Entity.new(entity)
    end

    test "returns an :ok tuple with nil if the entity descriptor is not present" do
      ukamf_xml = File.read!("test/support/dynamic/ukfederation-metadata.xml")
      assert {:ok, nil} = XMLProcessor.extract_entity(ukamf_xml, "https://not-indiid.net/idp/shibboleth")
    end

    test "returns an :error tuple if passed bad XML" do
      assert {:error, _error_will_vary} = XMLProcessor.extract_entity(
               "So much bad XML here",
               "https://indiid.net/idp/shibboleth"
             )
    end

  end

  describe "extract_entity!/3" do


    test "returns a an entity descriptor XML fragment if present in the aggregate" do
      ukamf_xml = File.read!("test/support/dynamic/ukfederation-metadata.xml")
      entity = XMLProcessor.extract_entity!(ukamf_xml, "https://indiid.net/idp/shibboleth")
      assert %{uri: "https://indiid.net/idp/shibboleth"} = Smee.Entity.new(entity)
    end

    test "returns an :ok tuple with nil if the entity descriptor is not present" do
      ukamf_xml = File.read!("test/support/dynamic/ukfederation-metadata.xml")
      
      assert_raise(
        RuntimeError,
        fn -> XMLProcessor.extract_entity!(ukamf_xml, "https://not-indiid.net/idp/shibboleth")
        end
      )
      
    end

    test "returns an :error tuple if passed bad XML" do
      
      assert_raise(
        RuntimeError,
        fn -> XMLProcessor.extract_entity!(
                "So much bad XML here",
                "https://indiid.net/idp/shibboleth"
              )
        end
      )
             
    end

  end
  
  describe "backend/1" do

    test "returns the module of the specified backend when a backend alias is provided" do
      assert Smee.XMLProcessor.LibXMLTools = XMLProcessor.backend(:libxml_tools)
    end

    test "returns the module of the specified backend when a backend module is provided" do
      assert Smee.XMLProcessor.LibXMLTools = XMLProcessor.backend(Smee.XMLProcessor.LibXMLTools)
    end

    test "falls back to default XML backend if specified backend does not exist" do
      assert Smee.XMLProcessor.Uppsala = XMLProcessor.backend(:does_not_exist)
    end

  end


  describe "registered_backends/0" do


  end


end
