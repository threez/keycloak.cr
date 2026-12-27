# Specs against a local stub server, they don't need a Keycloak instance:
#
#     crystal spec spec/unit
require "spec"
require "http/server"
require "../../src/keycloak"

class StubKeycloak
  getter requests = [] of {String, String, HTTP::Headers}
  property reply : {Int32, String} = {200, "[]"}
  property expires_in = 60

  def initialize(@realm_path = "/realms/test")
    @server = HTTP::Server.new { |context| handle(context) }
    @address = @server.bind_tcp("127.0.0.1", 0)
    spawn { @server.listen }
    Fiber.yield
  end

  def close
    @server.close
  end

  def issuer
    "http://#{@address}#{@realm_path}"
  end

  def client
    Keycloak::Client.new("#{issuer}/.well-known/openid-configuration", "id", "secret")
  end

  private def handle(context)
    path = context.request.path
    if path.ends_with?("/openid-configuration")
      context.response.print({issuer: issuer, authorization_endpoint: "#{issuer}/auth",
                              token_endpoint: "#{issuer}/token", jwks_uri: "#{issuer}/certs"}.to_json)
    elsif path.ends_with?("/token")
      context.response.print({access_token: "token-#{Random.rand(1_000_000)}", expires_in: expires_in}.to_json)
    else
      @requests << {context.request.method, URI.parse(context.request.resource).request_target, context.request.headers}
      context.response.status_code = reply[0]
      context.response.print reply[1]
    end
  end
end

private def with_stub(*args, &)
  stub = StubKeycloak.new(*args)
  begin
    yield stub, stub.client
  ensure
    stub.close
  end
end

describe Keycloak::Client do
  it "connects to the port of the issuer" do
    with_stub do |stub, client|
      client.users(max: 1).should be_empty
      stub.requests.first[1].should eq("/admin/realms/test/users?max=1")
    end
  end

  it "only rewrites the realm part of the issuer" do
    with_stub("/realms-proxy/realms/realms") do |stub, client|
      client.users
      stub.requests.first[1].should eq("/realms-proxy/admin/realms/realms/users")
    end
  end

  it "passes the criteria to user_count" do
    with_stub do |stub, client|
      stub.reply = {200, "2"}
      client.user_count(email: "a@b.c", email_verified: true, enabled: false,
        firstname: "f", lastname: "l", search: "s", username: "u").should eq(2)
      query = URI.parse(stub.requests.first[1]).query_params
      query.to_h.should eq({
        "email" => "a@b.c", "emailVerified" => "true", "enabled" => "false",
        "firstName" => "f", "lastName" => "l", "search" => "s", "username" => "u",
      })
    end
  end

  it "passes pagination to group_members" do
    with_stub do |stub, client|
      client.group_members("g", brief: true, first: 10, max: 5)
      stub.requests.first[1].should eq("/admin/realms/test/groups/g/members?briefRepresentation=true&first=10&max=5")
    end
  end

  it "fetches the sessions of a user" do
    with_stub do |stub, client|
      stub.reply = {200, %([{"id":"s1","userId":"u1","start":1700000000000,"clients":{"c":"web"}}])}
      sessions = client.user_sessions("u1")
      stub.requests.first[1].should eq("/admin/realms/test/users/u1/sessions")
      sessions.first.id.should eq("s1")
      sessions.first.start.should eq(Time.unix(1_700_000_000))
    end
  end

  it "does not pile up request callbacks" do
    with_stub do |stub, client|
      5.times { client.users }
      client.@http_client.as(HTTP::Client).@before_request.as(Array).size.should eq(1)
      stub.requests.each(&.[2]["Authorization"].should(start_with("Bearer token-")))
    end
  end

  it "uses a new token once the old one expired" do
    with_stub do |stub, client|
      stub.expires_in = 0
      client.users
      sleep 1.millisecond
      client.users
      tokens = stub.requests.map(&.[2]["Authorization"])
      tokens[0].should_not eq(tokens[1])
    end
  end
end

describe Keycloak::Representation do
  it "parses client roles" do
    json = %({"id":"1","clientRoles":{"realm-management":["view-users"]}})
    Keycloak::Representation::Group.from_json(json).client_roles.should eq({"realm-management" => ["view-users"]})
    Keycloak::Representation::User.from_json(json).client_roles.should eq({"realm-management" => ["view-users"]})
  end

  it "defaults collections to empty" do
    user = Keycloak::Representation::User.new
    user.attributes.should be_empty
    user.realm_roles.should be_empty
    user.client_consents.should be_empty
  end
end
