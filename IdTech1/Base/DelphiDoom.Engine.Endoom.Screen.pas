{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the end screen over IdTech1\Endoom                      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Endoom.Screen;

{$I Doom32.inc}

interface

uses
  System.SysUtils,
  d_delphi,
  d_event,
  DelphiDoom.Endoom.Intf,
  DelphiDoom.Logging.Intf,
  DelphiDoom.Zone.Intf,
  DelphiDoom.Engine.Wad.Lumps.Intf,
  DelphiDoom.Engine.Endoom.Intf,
  DelphiDoom.Engine.Endoom.Presenter.Intf,
  DelphiDoom.Engine.Shutdown.Intf,
  DelphiDoom.Engine.Video.Screens.Intf;

type
  /// <summary>
  ///   E_Init, E_Drawer, E_Ticker, E_Responder and E_ShutDown of the old e_endoom.pas: the
  ///   bytes of the lump, of DOSFONT and the palette come from the WAD and the video of the
  ///   engine, the picture from the renderer of IdTech1\Endoom, the time from its session and
  ///   the way the picture is shown from the presenter
  /// </summary>
  TEngineEndoomScreen = class(TInterfacedObject, IEngineEndoomScreen)
  strict private
    FRenderer: IEndoomRenderer;
    FSession: IEndoomSession;
    FLumpName: TFunc<string>;
    FLumps: IEngineLumps;
    FZone: IZoneAllocator;
    FLog: ILog;
    FShutdown: IEngineShutdown;
    FScreens: IEngineScreens;
    FPresenter: IEngineEndoomPresenter;
    FScreen: TBytes;
    FFont: TBytes;
    FColors: TBytes;
    procedure SetGamePalette;
  public
    /// <summary>The end screen over its renderer, its session and the services of the engine</summary>
    /// <param name="ARenderer">Draws the picture of the text screen</param>
    /// <param name="ASession">The time of the screen: blinking, keys, end</param>
    /// <param name="ALumpName">The name of the lump, asked when it is drawn (DEHACKED can change it)</param>
    /// <param name="ALumps">DOSFONT and the lump of the end screen</param>
    /// <param name="AZone">Gives back the cached copies of the lumps and of the palette</param>
    /// <param name="ALog">Receives the warning of a missing DOSFONT</param>
    /// <param name="AShutdown">Closes the program when the screen is over (I_Quit)</param>
    /// <param name="AScreens">The palette of the video</param>
    /// <param name="APresenter">Shows the picture on the renderer of this program</param>
    /// <remarks>Raises EArgumentNilException if one of them is nil</remarks>
    constructor Create(const ARenderer: IEndoomRenderer; const ASession: IEndoomSession;
      const ALumpName: TFunc<string>; const ALumps: IEngineLumps; const AZone: IZoneAllocator;
      const ALog: ILog; const AShutdown: IEngineShutdown; const AScreens: IEngineScreens;
      const APresenter: IEngineEndoomPresenter);
    /// <summary>Reads DOSFONT and the palette, and starts the count of the screen (E_Init)</summary>
    procedure Initialize;
    /// <summary>Draws the lump, again only when the picture changed, and shows it (E_Drawer)</summary>
    procedure Draw;
    /// <summary>One tic of the session; closes the program when it is over (E_Ticker)</summary>
    procedure Tick;
    /// <summary>A key released on the screen closes the program (E_Responder)</summary>
    function Respond(const AEvent: Pevent_t): Boolean;
    /// <summary>Frees the pictures (E_ShutDown)</summary>
    procedure Shutdown;
    /// <summary>The texture of the presenter; nil in the software renderer</summary>
    function Pixels32: PLongWordArray;
  end;

implementation

uses
  g_game,
  doomdef,
  DelphiDoom.Endoom.Types,
  v_data,
  DelphiDoom.Zone.Types;

const
  SRendererIsNil = 'TEngineEndoomScreen: the renderer is nil';
  SSessionIsNil = 'TEngineEndoomScreen: the session is nil';
  SLumpNameIsNil = 'TEngineEndoomScreen: the name of the lump is nil';
  SLumpsIsNil = 'TEngineEndoomScreen: the lumps are nil';
  SZoneIsNil = 'TEngineEndoomScreen: the zone is nil';
  SLogIsNil = 'TEngineEndoomScreen: the log is nil';
  SShutdownIsNil = 'TEngineEndoomScreen: the shutdown is nil';
  SScreensIsNil = 'TEngineEndoomScreen: the screens are nil';
  SPresenterIsNil = 'TEngineEndoomScreen: the presenter is nil';
  SMissingDosFont = 'E_Init(): Can not find DOSFONT lump'#13#10;

{ TEngineEndoomScreen }

constructor TEngineEndoomScreen.Create(const ARenderer: IEndoomRenderer;
  const ASession: IEndoomSession; const ALumpName: TFunc<string>; const ALumps: IEngineLumps;
  const AZone: IZoneAllocator; const ALog: ILog; const AShutdown: IEngineShutdown;
  const AScreens: IEngineScreens; const APresenter: IEngineEndoomPresenter);
begin
  inherited Create;
  if not Assigned(ALumps) then
    raise EArgumentNilException.Create(SLumpsIsNil);
  if not Assigned(AZone) then
    raise EArgumentNilException.Create(SZoneIsNil);
  if not Assigned(ALog) then
    raise EArgumentNilException.Create(SLogIsNil);
  if not Assigned(AShutdown) then
    raise EArgumentNilException.Create(SShutdownIsNil);
  if not Assigned(AScreens) then
    raise EArgumentNilException.Create(SScreensIsNil);
  if not Assigned(ARenderer) then
    raise EArgumentNilException.Create(SRendererIsNil);
  if not Assigned(ASession) then
    raise EArgumentNilException.Create(SSessionIsNil);
  if not Assigned(ALumpName) then
    raise EArgumentNilException.Create(SLumpNameIsNil);
  if not Assigned(APresenter) then
    raise EArgumentNilException.Create(SPresenterIsNil);
  FLumps := ALumps;
  FZone := AZone;
  FLog := ALog;
  FShutdown := AShutdown;
  FScreens := AScreens;
  FRenderer := ARenderer;
  FSession := ASession;
  FLumpName := ALumpName;
  FPresenter := APresenter;
end;

procedure TEngineEndoomScreen.SetGamePalette;
var
  LPalette: PByteArray;
begin
  LPalette := TVideoDataRoutines.V_ReadPalette(ZONE_TAG_STATIC);
  FScreens.SetPalette(LPalette);
  FZone.ChangeTag(LPalette, ZONE_TAG_CACHE);
end;

procedure TEngineEndoomScreen.Initialize;
var
  LFontLump: Integer;
  LIndex: Integer;
  LSource: Pointer;
begin
  FSession.Start;
  LFontLump := FLumps.CheckNumForName('DOSFONT');
  if LFontLump >= 0 then
  begin
    SetLength(FFont, FLumps.LengthOf(LFontLump));
    if Length(FFont) > 0 then
    begin
      LSource := FLumps.Cache(LFontLump, ZONE_TAG_STATIC);
      Move(LSource^, FFont[0], Length(FFont));
      FZone.ChangeTag(LSource, ZONE_TAG_CACHE);
    end;
  end
  else
  begin
    FLog.Warning(SMissingDosFont);
    SetLength(FFont, 0);
  end;

  SetGamePalette;

  SetLength(FColors, ENDOOM_COLOR_COUNT);
  for LIndex := 0 to ENDOOM_COLOR_COUNT - 1 do
    FColors[LIndex] := FScreens.NearestColorInCurrentPalette(ENDOOM_COLORS[LIndex]);
end;

procedure TEngineEndoomScreen.Draw;
var
  LLump: Integer;
  LData: TBytes;
  LSource: Pointer;
begin
  SetGamePalette;

  if FSession.NeedsRedraw then
  begin
    LLump := FLumps.GetNumForName(FLumpName());
    SetLength(LData, FLumps.LengthOf(LLump));
    if Length(LData) > 0 then
    begin
      LSource := FLumps.Cache(LLump, ZONE_TAG_STATIC);
      Move(LSource^, LData[0], Length(LData));
      FZone.ChangeTag(LSource, ZONE_TAG_CACHE);
    end;
    FRenderer.RenderIndexed(LData, FFont, FColors, FSession.IsBlinkVisible, FScreen);
    FSession.Drawn;
  end;

  // at every frame, also when the picture did not change: the screen is drawn over
  FPresenter.Present(FScreen);
end;

procedure TEngineEndoomScreen.Tick;
begin
  if FSession.Tick then
    FShutdown.Quit;
end;

function TEngineEndoomScreen.Respond(const AEvent: Pevent_t): Boolean;
begin
  if AEvent._type <> ev_keyup then
  begin
    Result := False;
    Exit;
  end;

  if TGameSession.GameState = GS_ENDOOM then
  begin
    Result := FSession.AcceptsKey;
    if Result then
      FShutdown.Quit;
  end
  else
    Result := False;
end;

procedure TEngineEndoomScreen.Shutdown;
begin
  SetLength(FScreen, 0);
  SetLength(FFont, 0);
  FPresenter.Release;
end;

function TEngineEndoomScreen.Pixels32: PLongWordArray;
begin
  Result := FPresenter.Pixels32;
end;

end.
