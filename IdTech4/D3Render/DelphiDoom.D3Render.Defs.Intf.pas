{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - entity and light definitions (contract)   }
{                                                                              }
{  The part of idRenderWorld (RenderWorld.h) that adds, updates and frees the  }
{  definitions of entities and lights. Written for the repository.             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.Defs.Intf;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.D3Render.Types;

type
  /// <summary>The entities and lights of a render world, by handle, and the areas they are in</summary>
  ID3RenderDefs = interface
    ['{6C2E1A40-9B3D-4E57-8A1F-2D0B5C7E9A23}']
    /// <summary>A new entity, in the first free handle (AddEntityDef)</summary>
    function AddEntityDef(const AParms: TD3RenderEntityParms): Integer;
    /// <summary>Changes an entity, or makes it in that handle (UpdateEntityDef)</summary>
    procedure UpdateEntityDef(const AHandle: Integer; const AParms: TD3RenderEntityParms);
    /// <summary>Frees an entity; a bad handle only prints a message (FreeEntityDef)</summary>
    procedure FreeEntityDef(const AHandle: Integer);
    /// <summary>The parameters of an entity; false for a bad handle (GetRenderEntity)</summary>
    function GetRenderEntity(const AHandle: Integer; out AParms: TD3RenderEntityParms): Boolean;
    /// <summary>The areas an entity has a reference in, in the order they were added (empty for a bad handle)</summary>
    function EntityAreas(const AHandle: Integer): TArray<Integer>;
    /// <summary>The number of entity handles, free ones and the models of the areas included</summary>
    function NumEntityDefs: Integer;
    /// <summary>A new light, in the first free handle (AddLightDef)</summary>
    function AddLightDef(const AParms: TD3RenderLightParms): Integer;
    /// <summary>Changes a light, or makes it in that handle (UpdateLightDef)</summary>
    procedure UpdateLightDef(const AHandle: Integer; const AParms: TD3RenderLightParms);
    /// <summary>Frees a light; a bad handle only prints a message (FreeLightDef)</summary>
    procedure FreeLightDef(const AHandle: Integer);
    /// <summary>The parameters of a light; false for a bad handle (GetRenderLight)</summary>
    function GetRenderLight(const AHandle: Integer; out AParms: TD3RenderLightParms): Boolean;
    /// <summary>
    ///   The areas a light has a reference in, in the order they were added (empty for a bad handle); a light that
    ///   flows through the portals (prelight model) has an area once for every chain of portals that reaches it
    /// </summary>
    function LightAreas(const AHandle: Integer): TArray<Integer>;
    /// <summary>The area of the origin of a light, -1 if none or a bad handle</summary>
    function LightArea(const AHandle: Integer): Integer;
    /// <summary>The number of light handles, free ones included</summary>
    function NumLightDefs: Integer;
  end;

implementation

end.
