defmodule SmeeXMLProcessorTest do
  use ExUnit.Case, async: false
  
  describe "xxxx/1" do
    test "returns entity_id from parsed XML, as :uri in a map" do
      assert %{uri: "https://indiid.net/idp/shibboleth"} = XPaths.entity_ids(@idp_xdoc)
    end

  end

end
