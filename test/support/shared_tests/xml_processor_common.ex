defmodule SmeeSharedTests.XMLProcessorCommon do

  @moduledoc false

  defmacro __using__(opts) do

    module = Keyword.get(opts, :module)

    quote do
      use ExUnit.Case

      alias unquote(module), as: ThisBackend


      alias Smee.Source
      alias Smee.Resources
      alias Smee.Metadata
      alias Smee.Fetch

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

      describe "well_formed/1" do

        test "returns the same XML if passed valid XML" do
          assert {:ok, @valid_metadata_xml} = ThisBackend.well_formed(
                   @valid_metadata_xml
                 )
        end

        test "returns an error if XML if invalid" do
          assert {:error, _error_will_vary} = ThisBackend.well_formed(@invalid_metadata_xml)
        end

      end

      describe "tidy/1" do

        test "returns tidied XML if passed valid XML" do

          {:ok, text} = ThisBackend.tidy(
                    @valid_metadata_xml
                  )

          IO.puts text
                  
          assert {:ok, "<?xml version=\"1.0\" encoding=\"UTF-8\"?>" <> _} = ThisBackend.tidy(
                   @valid_metadata_xml
                 )
        end

        test "returns an error if XML if invalid" do
          assert {:error, _error_will_vary} = ThisBackend.tidy(@invalid_metadata_xml)
        end

      end

      describe "validate/2" do

        test "returns an :ok tuple with validated XML if the XML is actually valid" do
          assert {:ok, _xml} = ThisBackend.validate(@valid_metadata_xml)
        end

        test "returns an :error tuple with message if XML is invalid" do
          assert {:error, _error_will_vary} = ThisBackend.validate(@invalid_metadata_xml)
        end

        test "returns an :ok tuple for single entity XML" do
          assert {:ok, _xml} = ThisBackend.validate(@valid_single_metadata_xml)
        end

        test "returns an :ok tuple for large and live UKAMF metadata" do
          ukamf_xml = File.read!("test/support/dynamic/ukfederation-metadata.xml")
          assert {:ok, _xml} = ThisBackend.validate(ukamf_xml)
        end

      end

      describe "verify/2" do

        test "returns an :ok tuple if the metadata is correctly verified using the appropriate certificate filename" do
          ukamf_xml = File.read!("test/support/dynamic/ukfederation-metadata.xml")
          assert {:ok, true} = ThisBackend.verify(ukamf_xml, @ukamf_cert_file)
        end

        test "returns an :error tuple if the metadata has been tempered with" do
          assert {:error, _error_will_vary} = ThisBackend.verify(@tampered_xml, @ukamf_cert_file)
        end

        test "returns an :error tuple if certificate is nonsense" do
          assert {:error, _error_will_vary} = ThisBackend.verify(@tampered_xml, @bad_cert_file)
        end

      end

      describe "transform/2" do

        test "Can apply a stylesheet to metadata XML and return the result in an :ok tuple" do
          {:ok, updated_metadata} = ThisBackend.transform(@adfs_single_md, @adfs_xslt_stylesheet)
          refute String.contains?(updated_metadata, "ds:Signature")
          refute String.contains?(updated_metadata, "RoleDescriptor")
          refute String.contains?(updated_metadata, "SPSSODescriptor")
        end

        test "Can also return plain text" do
          ukamf_xml = File.read!("test/support/dynamic/ukfederation-metadata.xml")
          {:ok, "https://idp2.iay.org.uk/idp/shibboleth urn:mace:ac.uk:sdss.ac.uk:provider:identity:dur.ac.uk" <> _} =
            ThisBackend.transform(ukamf_xml, @list_ids_s)
        end

        test "returns an :error tuple with message if XML is invalid" do
          assert {:error, _message} = ThisBackend.transform(@invalid_metadata_xml, @adfs_xslt_stylesheet)
        end

        test "returns an :error tuple with message if XSLT is bad" do
          assert {:error, _message} = ThisBackend.transform(@adfs_single_md, "VERY BAD XSLT")
        end

      end

      describe "transform/3" do

        test "returns xml in an :ok tuple with the XML validUntil value updated, when passed a date as a string param" do
          {:ok, updated_xml} = ThisBackend.transform(@valid_metadata_xml, @vu_xslt_stylesheet, validUntil: @xml_now)
          assert String.contains?(updated_xml, "validUntil=\"#{@xml_now}\">")
        end

        test "returns xml in an :ok tuple when passed an entityID (tested using the extract entity xslt)" do
          ukamf_xml = File.read!("test/support/dynamic/ukfederation-metadata.xml")
          {:ok, entity} = ThisBackend.transform(ukamf_xml, @entity_s, entityID: "https://indiid.net/idp/shibboleth")
          assert %{uri: "https://indiid.net/idp/shibboleth"} = Smee.Entity.new(entity)
        end

        test "Can also return plain text" do
          ukamf_xml = File.read!("test/support/dynamic/ukfederation-metadata.xml")
          {:ok, "https://idp2.iay.org.uk/idp/shibboleth urn:mace:ac.uk:sdss.ac.uk:provider:identity:dur.ac.uk" <> _} =
            ThisBackend.transform(ukamf_xml, @list_ids_s)
        end

        test "returns an :error tuple with message if XML is invalid" do
          assert {:error, _message} = ThisBackend.transform(@invalid_metadata_xml, @adfs_xslt_stylesheet, [])
        end

        test "returns an :error tuple with message if XSLT is bad" do
          assert {:error, _message} = ThisBackend.transform(@adfs_single_md, "VERY BAD XSLT", [])
        end

      end

      describe "list_ids/1" do

        test "returns a list of all entity IDs in the metadata, in an :ok tuple" do
          ukamf_xml = File.read!("test/support/dynamic/ukfederation-metadata.xml")
          {
            :ok,
            ["https://idp2.iay.org.uk/idp/shibboleth", "urn:mace:ac.uk:sdss.ac.uk:provider:identity:dur.ac.uk" | _]
          } =
            ThisBackend.list_ids(ukamf_xml)
        end

        test "returns an :error tuple if passed bad XML" do
          {:error, _error_will_vary} = ThisBackend.list_ids(
            "This is definitely not XML"
          )
        end

      end

      describe "extract_entity/2" do

        test "returns a an entity descriptor XML fragment if present in the aggregate, in an :ok tuple" do
          ukamf_xml = File.read!("test/support/dynamic/ukfederation-metadata.xml")
          {:ok, entity} = ThisBackend.extract_entity(ukamf_xml, "https://indiid.net/idp/shibboleth")
          assert %{uri: "https://indiid.net/idp/shibboleth"} = Smee.Entity.new(entity)
        end

        test "returns an :ok tuple with nil if the entity descriptor is not present" do
          ukamf_xml = File.read!("test/support/dynamic/ukfederation-metadata.xml")
          assert {:ok, nil} = ThisBackend.extract_entity(ukamf_xml, "https://not-indiid.net/idp/shibboleth")
        end

        test "returns an :error tuple if passed bad XML" do
          assert {:error, _error_will_vary} = ThisBackend.extract_entity(
                   "So much bad XML here",
                   "https://indiid.net/idp/shibboleth"
                 )
        end

      end
      
    end

  end
end