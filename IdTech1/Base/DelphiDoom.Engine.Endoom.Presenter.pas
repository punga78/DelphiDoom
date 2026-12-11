{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the end screen on the software renderer                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Endoom.Presenter;

{$I Doom32.inc}

interface

uses
  System.SysUtils,
  d_delphi,
  DelphiDoom.Engine.Endoom.Presenter.Intf,
  DelphiDoom.Engine.Video.Screens.Intf;

type
  /// <summary>
  ///   IEngineEndoomPresenter of the software renderer: the picture goes on the screen, there is no texture
  /// </summary>
  TEngineEndoomPresenter = class(TInterfacedObject, IEngineEndoomPresenter)
  strict private
    FScreens: IEngineScreens;
  public
    /// <summary>A presenter over the screen of the software renderer</summary>
    /// <param name="AScreens">The screen of the software renderer</param>
    /// <remarks>Raises EArgumentNilException if it is nil</remarks>
    constructor Create(const AScreens: IEngineScreens);
    /// <summary>V_CopyCustomScreen on SCN_FG</summary>
    procedure Present(const AScreen: TBytes);
    /// <summary>Always nil</summary>
    function Pixels32: PLongWordArray;
    /// <summary>Nothing to free</summary>
    procedure Release;
  end;

implementation

uses
  v_data,
  DelphiDoom.Endoom.Types;

const
  SScreensIsNil = 'TEngineEndoomPresenter: the screens are nil';

{ TEngineEndoomPresenter }

constructor TEngineEndoomPresenter.Create(const AScreens: IEngineScreens);
begin
  inherited Create;
  if not Assigned(AScreens) then
    raise EArgumentNilException.Create(SScreensIsNil);
  FScreens := AScreens;
end;

procedure TEngineEndoomPresenter.Present(const AScreen: TBytes);
begin
  FScreens.CopyCustomScreen(PByteArray(@AScreen[0]), ENDOOM_WIDTH, ENDOOM_HEIGHT, SCN_FG);
end;

function TEngineEndoomPresenter.Pixels32: PLongWordArray;
begin
  Result := nil;
end;

procedure TEngineEndoomPresenter.Release;
begin
end;

end.
