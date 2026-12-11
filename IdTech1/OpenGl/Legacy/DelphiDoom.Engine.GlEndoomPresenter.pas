{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the end screen in the OpenGL build                     }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.GlEndoomPresenter;

{$I Doom32.inc}

interface

uses
  System.SysUtils,
  d_delphi,
  DelphiDoom.Endoom.Intf,
  DelphiDoom.Engine.Endoom.Presenter.Intf,
  DelphiDoom.Engine.Video.Screens.Intf;

type
  /// <summary>
  ///   IEngineEndoomPresenter of the OpenGL executables: the picture becomes the pixels of a texture,
  ///   that the end of the frame (TEngineGlFrameEnder) loads and draws
  /// </summary>
  TEngineGlEndoomPresenter = class(TInterfacedObject, IEngineEndoomPresenter)
  strict private
    FRenderer: IEndoomRenderer;
    FScreens: IEngineScreens;
    FScreen32: TArray<Cardinal>;
    FPixels32: PLongWordArray;
  public
    /// <summary>A presenter that converts with the renderer and the palette of the video</summary>
    /// <param name="ARenderer">Turns the indexes of the palette into pixels of 32 bits</param>
    /// <param name="AScreens">The palette of the video</param>
    /// <remarks>Raises EArgumentNilException if one of them is nil</remarks>
    constructor Create(const ARenderer: IEndoomRenderer; const AScreens: IEngineScreens);
    /// <summary>Converts the picture with the palette of the video</summary>
    procedure Present(const AScreen: TBytes);
    /// <summary>The pixels of the texture, nil before Present and after Release</summary>
    function Pixels32: PLongWordArray;
    /// <summary>Frees the pixels</summary>
    procedure Release;
  end;

implementation

uses
  DelphiDoom.Endoom.Types,
  DelphiDoom.Engine.Endoom.Intf;

const
  SRendererIsNil = 'TEngineGlEndoomPresenter: the renderer is nil';
  SScreensIsNil = 'TEngineGlEndoomPresenter: the screens are nil';

{ TEngineGlEndoomPresenter }

constructor TEngineGlEndoomPresenter.Create(const ARenderer: IEndoomRenderer;
  const AScreens: IEngineScreens);
begin
  inherited Create;
  if not Assigned(ARenderer) then
    raise EArgumentNilException.Create(SRendererIsNil);
  if not Assigned(AScreens) then
    raise EArgumentNilException.Create(SScreensIsNil);
  FRenderer := ARenderer;
  FScreens := AScreens;
end;

procedure TEngineGlEndoomPresenter.Present(const AScreen: TBytes);
var
  LPalette: array[0..ENDOOM_PALETTE_SIZE - 1] of Cardinal;
begin
  // the texture is 1024x256: the renderer fills the first 200 rows, the rest stays at zero
  if Length(FScreen32) = 0 then
    SetLength(FScreen32, ENDOOM_TEXTURE_WIDTH * ENDOOM_TEXTURE_HEIGHT);
  FScreens.CopyVideoPalette(PLongWordArray(@LPalette[0]));
  FRenderer.ConvertToRgb32(AScreen, LPalette, ENDOOM_TEXTURE_WIDTH, FScreen32);
  FPixels32 := PLongWordArray(@FScreen32[0]);
end;

function TEngineGlEndoomPresenter.Pixels32: PLongWordArray;
begin
  Result := FPixels32;
end;

procedure TEngineGlEndoomPresenter.Release;
begin
  FPixels32 := nil;
  SetLength(FScreen32, 0);
end;

end.
