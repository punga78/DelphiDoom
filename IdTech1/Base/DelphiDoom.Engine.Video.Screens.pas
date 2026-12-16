{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the screens and the palette over v_video               }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Video.Screens;

{$I Doom32.inc}

interface

uses
  System.SysUtils,
  d_delphi,
  DelphiDoom.Engine.Video.DisplayOutput.Intf,
  DelphiDoom.Engine.Video.Screens.Intf;

type
  /// <summary>
  ///   IEngineScreens over the functions of v_video.pas and of the video of the game
  ///   (IEngineDisplayOutput): the only class that the classes of the engine need to reach them
  ///   for the palette and for whole pictures
  /// </summary>
  TEngineScreens = class(TInterfacedObject, IEngineScreens)
  strict private
    FDisplay: IEngineDisplayOutput;
  public
    /// <summary>Works on the video of the renderer of this program</summary>
    /// <remarks>Raises EArgumentNilException if ADisplay is nil</remarks>
    constructor Create(const ADisplay: IEngineDisplayOutput);
    /// <summary>V_SetPalette, then the palette of the display</summary>
    procedure SetPalette(const APalette: PByteArray);
    /// <summary>The nearest color of curpal</summary>
    function NearestColorInCurrentPalette(const AColor: Cardinal): Integer;
    /// <summary>The nearest color of default_palette</summary>
    function NearestColorInDefaultPalette(const AColor: Cardinal): Integer;
    /// <summary>Copies videopal</summary>
    procedure CopyVideoPalette(const ADestination: PLongWordArray);
    /// <summary>V_CopyCustomScreen</summary>
    procedure CopyCustomScreen(const ASource: PByteArray; const AWidth: Integer;
      const AHeight: Integer; const ADestination: Integer);
  end;

implementation

uses
  v_video;

const
  SDisplayIsNil = 'TEngineScreens: the display is nil';

{ TEngineScreens }

constructor TEngineScreens.Create(const ADisplay: IEngineDisplayOutput);
begin
  inherited Create;
  if not Assigned(ADisplay) then
    raise EArgumentNilException.Create(SDisplayIsNil);
  FDisplay := ADisplay;
end;

procedure TEngineScreens.SetPalette(const APalette: PByteArray);
begin
  TVideoRoutines.V_SetPalette(APalette);
  FDisplay.SetPalette(APalette);
end;

function TEngineScreens.NearestColorInCurrentPalette(const AColor: Cardinal): Integer;
begin
  Result := TVideoRoutines.V_FindAproxColorIndex(@TVideoRoutines.curpal, AColor);
end;

function TEngineScreens.NearestColorInDefaultPalette(const AColor: Cardinal): Integer;
begin
  Result := TVideoRoutines.V_FindAproxColorIndex(TVideoRoutines.default_palette, AColor);
end;

procedure TEngineScreens.CopyVideoPalette(const ADestination: PLongWordArray);
var
  LIndex: Integer;
begin
  for LIndex := 0 to 255 do
    ADestination[LIndex] := videopal[LIndex];
end;

procedure TEngineScreens.CopyCustomScreen(const ASource: PByteArray; const AWidth: Integer;
  const AHeight: Integer; const ADestination: Integer);
begin
  TVideoRoutines.V_CopyCustomScreen(ASource, AWidth, AHeight, ADestination);
end;

end.
