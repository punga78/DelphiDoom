{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the handles of the entity definitions     }
{  (contract)                                                                  }
{                                                                              }
{  Whether a handle names an entity definition, without the message of         }
{  GetRenderEntity for a freed one. Written for the repository.                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.EntityHandles.Intf;

{$I DelphiDoom.D3Render.inc}

interface

type
  /// <summary>
  ///   The handles of the entity definitions of a world: a counter that walks 0 .. NumEntityDefs - 1 skips the freed
  ///   ones (GetRenderEntity prints a message for them, as the original)
  /// </summary>
  ID3RenderEntityHandles = interface
    ['{C47E0B95-3A1D-4F62-9B88-2E5D6A0F7C13}']
    /// <summary>The handle names an entity definition (in range and not freed)</summary>
    function IsEntityDef(const AHandle: Integer): Boolean;
  end;

implementation

end.
