{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the handles of the light definitions      }
{  (contract)                                                                  }
{                                                                              }
{  Whether a handle names a light definition, without the message of           }
{  GetRenderLight for a freed one. Written for the repository.                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.LightHandles.Intf;

{$I DelphiDoom.D3Render.inc}

interface

type
  /// <summary>
  ///   The handles of the light definitions of a world: a counter that walks 0 .. NumLightDefs - 1 skips the freed
  ///   ones (the muzzle flashes of the weapons free theirs; GetRenderLight prints a message for them, as the
  ///   original)
  /// </summary>
  ID3RenderLightHandles = interface
    ['{5B2E9F40-7C13-4A86-9D51-E08A3C6B2F74}']
    /// <summary>The handle names a light definition (in range and not freed)</summary>
    function IsLightDef(const AHandle: Integer): Boolean;
  end;

implementation

end.
