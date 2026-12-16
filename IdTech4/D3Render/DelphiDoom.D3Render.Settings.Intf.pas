{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the cvars of the world (contract)         }
{                                                                              }
{  The renderer cvars that change what the render world decides, as a small    }
{  contract of the world instead of global cvars. Written for the repository.  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.Settings.Intf;

{$I DelphiDoom.D3Render.inc}

interface

type
  /// <summary>
  ///   The cvars of a render world (get it with <c>Supports(World, ID3RenderSettings, Settings)</c>). A change
  ///   applies to the lights added or reshaped after it, as with the cvars of the original
  /// </summary>
  ID3RenderSettings = interface
    ['{B7E2C415-3A9D-4F60-8C1E-52D0A7F4E913}']
    /// <summary>
    ///   r_useLightPortalFlow (default true): a shadow casting light with a prelight model takes its areas from the
    ///   flow of its center through the portals, not from its volume pushed down the tree
    /// </summary>
    function UseLightPortalFlow: Boolean;
    /// <summary>Sets r_useLightPortalFlow</summary>
    procedure SetUseLightPortalFlow(const AValue: Boolean);
  end;

implementation

end.
