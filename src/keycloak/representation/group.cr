require "./base"

class Keycloak::Representation::Group < Keycloak::Representation::Base
  @[JSON::Field(key: "access")]
  property access : Hash(String, Bool) { {} of String => Bool }

  @[JSON::Field(key: "attributes")]
  property attributes : Hash(String, Array(String)) { {} of String => Array(String) }

  @[JSON::Field(key: "clientConsents")]
  property client_consents : Array(UserConsent) { [] of UserConsent }

  @[JSON::Field(key: "clientRoles")]
  property client_roles : Hash(String, Array(String)) { {} of String => Array(String) }

  @[JSON::Field(key: "id")]
  property id : String?

  @[JSON::Field(key: "name")]
  property name : String?

  @[JSON::Field(key: "realmRoles")]
  property realm_roles : Array(String) { [] of String }

  @[JSON::Field(key: "subGroups")]
  property sub_groups : Array(Group) { [] of Group }
end
