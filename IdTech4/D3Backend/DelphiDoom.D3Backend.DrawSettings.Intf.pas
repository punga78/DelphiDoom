{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the cvars of the drawing (contract)            }
{                                                                              }
{  The renderer cvars that the commands of the frame, the view and the depth   }
{  fill read (slice 2), apart from those of the state machine. Written for     }
{  the repository.                                                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.DrawSettings.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

type
  /// <summary>
  ///   The cvars of the drawing, read at every call as the idCVar of the original. The debugging cvars that only
  ///   decide whether RB_SetBuffer clears the screen (r_lockSurfaces, r_singleArea, r_showOverDraw) and the tools
  ///   (r_show*, r_showImages, r_skipRenderContext, r_debugRenderToTexture) are not here: they are off
  /// </summary>
  ID3BackendDrawSettings = interface
    ['{6F2B8D41-93C5-4E7A-B0A6-1D4C82E5F973}']
    /// <summary>r_offsetfactor (default 0): the factor of glPolygonOffset</summary>
    function OffsetFactor: Single;
    /// <summary>r_offsetunits (default -600): the units of glPolygonOffset, times the offset of the material</summary>
    function OffsetUnits: Single;
    /// <summary>r_lightScale (default 2): all light intensities are multiplied by it</summary>
    function LightScale: Single;
    /// <summary>r_singleTriangle (default false): only the first triangle of every surface is drawn</summary>
    function SingleTriangle: Boolean;
    /// <summary>r_skipRender (default false): the views with entities are not drawn</summary>
    function SkipRender: Boolean;
    /// <summary>
    ///   r_clear (default "2"): RB_SetBuffer clears the screen unless it is "0"; "2" black, "r g b" that color,
    ///   another value purple
    /// </summary>
    function ClearMode: string;
    /// <summary>r_finish (default false): glFinish before the swap</summary>
    function Finish: Boolean;
    /// <summary>r_frontBuffer (default false): the buffers are not swapped</summary>
    function FrontBuffer: Boolean;
    /// <summary>Sets r_offsetfactor</summary>
    procedure SetOffsetFactor(const AValue: Single);
    /// <summary>Sets r_offsetunits</summary>
    procedure SetOffsetUnits(const AValue: Single);
    /// <summary>Sets r_lightScale</summary>
    procedure SetLightScale(const AValue: Single);
    /// <summary>Sets r_singleTriangle</summary>
    procedure SetSingleTriangle(const AValue: Boolean);
    /// <summary>Sets r_skipRender</summary>
    procedure SetSkipRender(const AValue: Boolean);
    /// <summary>Sets r_clear</summary>
    procedure SetClearMode(const AValue: string);
    /// <summary>Sets r_finish</summary>
    procedure SetFinish(const AValue: Boolean);
    /// <summary>Sets r_frontBuffer</summary>
    procedure SetFrontBuffer(const AValue: Boolean);
  end;

implementation

end.
