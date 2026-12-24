{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the navigation files of the map           }
{                                                                              }
{  What the game asks of the aasList of idGameLocal.                           }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.Aas.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Geometry.Bounds, DelphiDoom.Aas.D3.Intf;

type
  /// <summary>
  ///   <c>idGameLocal::aasList</c> and <c>aasNames</c>: one navigator for each type of the <c>aas_types</c>
  ///   declaration
  /// </summary>
  ID3AasMaps = interface
    ['{7A1E4C93-58B0-4D6F-9C22-E7B3D05A18F4}']
    /// <summary>
    ///   The part of <c>idGameLocal::LoadMap</c>: reads <c>AMapName</c> with the extension of each type. A file that
    ///   is missing, or whose CRC is not the one of the geometry of the map, leaves that type without navigation
    /// </summary>
    procedure Load(const AMapName: AnsiString; const AMapCrc: Cardinal);
    /// <summary>idAAS::Shutdown of every type (the end of the map)</summary>
    procedure Unload;
    /// <summary>idGameLocal::GetAAS( name ): nil for an unknown type or one without a file</summary>
    function Find(const AName: AnsiString): IAasNavigator;
    /// <summary>
    ///   <c>idGameLocal::SetAASAreaState</c>: every type switches off (<c>AClosed</c>) or on again the areas with any
    ///   of <c>AAreaContents</c> that touch the bounds; a type without a file does nothing
    /// </summary>
    procedure SetAreaState(const ABounds: TGeoBounds; const AAreaContents: Integer; const AClosed: Boolean);
  end;

implementation

end.
