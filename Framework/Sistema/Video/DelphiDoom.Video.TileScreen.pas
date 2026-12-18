{******************************************************************************}
{                                                                              }
{  DelphiDoom: video library - the filling of a screen with a flat or a patch   }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Video.TileScreen;

interface

uses
  DelphiDoom.Video.PageDrawer.Intf;

type
  /// <summary>
  ///   The sequence of V_TileScreen8: a lump that is a flat is reduced to 64x64 and repeated on the 320x200
  ///   screen, a lump that is a patch is drawn at the positions of TVideoTileGrid. It decides, the host does.
  ///   Cold: once per page, no call per pixel
  /// </summary>
  TVideoTileScreen = class(TInterfacedObject, IVideoTileScreen)
  strict private
    FHost: IVideoTileHost;
  public
    /// <summary>AHost is required: EArgumentNilException when nil</summary>
    constructor Create(const AHost: IVideoTileHost);
    /// <summary>
    ///   Fills the screen AScreen with the lump ALumpName: a flat is shrunk to 64x64 and repeated, a patch is drawn at the positions of the tile grid on a 320x200 page.
    ///   Returns False when there is no such lump or it is neither a flat nor a valid patch.
    /// </summary>
    function Fill(const ALumpName: string; const AScreen: Integer): Boolean;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Video.TileGrid;

const
  SNilHost = 'The host of the tiled screens is nil';
  FLAT_SIZE = 64 * 64;
  PAGE_WIDTH = 320;
  PAGE_HEIGHT = 200;

{ TVideoTileScreen }

constructor TVideoTileScreen.Create(const AHost: IVideoTileHost);
begin
  inherited Create;
  if not Assigned(AHost) then
    raise EArgumentNilException.Create(SNilHost);
  FHost := AHost;
end;

function TVideoTileScreen.Fill(const ALumpName: string; const AScreen: Integer): Boolean;
var
  LLump: Integer;
  LSize: Integer;
  LFlat: TBytes;
  LWidth: Integer;
  LHeight: Integer;
  LLeftOffset: Integer;
  LTopOffset: Integer;
begin
  Result := False;
  LLump := FHost.CheckLump(ALumpName);
  if LLump < 0 then
    Exit;
  LSize := FHost.LumpLength(LLump);
  SetLength(LFlat, FLAT_SIZE);
  if FHost.ShrinkFlat(ALumpName, LSize, @LFlat[0]) then
  begin
    FHost.FillScreenWithFlat(@LFlat[0], AScreen);
    Result := True;
  end
  else if FHost.DescribePatch(LLump, LSize, LWidth, LHeight, LLeftOffset, LTopOffset) and
    (LWidth > 0) and (LHeight > 0) then
  begin
    FHost.FillScreenWithPatch(ALumpName,
      TVideoTileGrid.Positions(LWidth, LHeight, LLeftOffset, LTopOffset, PAGE_WIDTH, PAGE_HEIGHT), AScreen);
    Result := True;
  end;
end;

end.
