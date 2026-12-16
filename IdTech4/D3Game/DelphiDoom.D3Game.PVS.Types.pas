{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the types of the PVS                      }
{                                                                              }
{  The constants, pvsType_t and pvsHandle_t of game\Pvs.h. Written for the     }
{  repository.                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.PVS.Types;

{$I DelphiDoom.D3Game.inc}

interface

const
  /// <summary>MAX_CURRENT_PVS: the sets that can be held at the same time</summary>
  D3_MAX_CURRENT_PVS = 8;
  /// <summary>MAX_BOUNDS_AREAS: the areas a box is looked up in</summary>
  D3_MAX_BOUNDS_AREAS = 16;


type
  /// <summary>pvsType_t</summary>
  TD3PVSType = (
    /// <summary>PVS_NORMAL: through the portals, taking the state of the portals into account</summary>
    D3_PVS_NORMAL,
    /// <summary>PVS_ALL_PORTALS_OPEN: through the portals, as if all of them were open</summary>
    D3_PVS_ALL_PORTALS_OPEN,
    /// <summary>PVS_CONNECTED_AREAS: every area that is connected by open portals</summary>
    D3_PVS_CONNECTED_AREAS);

  /// <summary>pvsHandle_t: the index of a current set and the hash that tells a stale handle</summary>
  TD3PVSHandle = record
    /// <summary>The index of the current set, -1 for no set</summary>
    I: Integer;
    /// <summary>The hash of the source areas</summary>
    H: Cardinal;
    /// <summary>A handle that is no set (<c>i = -1</c>)</summary>
    class function None: TD3PVSHandle; static;
    /// <summary>The handle holds a set (<c>i != -1</c>)</summary>
    function IsSet: Boolean;
  end;


implementation

class function TD3PVSHandle.None: TD3PVSHandle;
begin
  Result.I := -1;
  Result.H := 0;
end;

function TD3PVSHandle.IsSet: Boolean;
begin
  Result := I <> -1;
end;


end.