defmodule SmeeXMLProcessorLibXMLToolsTest do
  use ExUnit.Case, async: false

  use SmeeSharedTests.XMLProcessorCommon, module: Smee.XMLProcessor.Legacy

  describe "tidy/1 (specific)" do

    test "returns tidied XML if passed valid XML" do
      assert {:ok, "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<EntitiesDescriptor" <> _} = ThisBackend.tidy(
               @valid_metadata_xml
             )
    end

    test "returns an error if XML if invalid" do
      assert {:error, _error_will_vary} = ThisBackend.tidy(@invalid_metadata_xml)
    end

  end
  
end
