{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the cinematic of the client                 }
{                                                                              }
{  CL_PlayCinematic_f, SCR_RunCinematic, SCR_DrawCinematic, SCR_StopCinematic  }
{  and the branch of RoQShutdown for a cinematic that alters the game state    }
{  (client\cl_cin.c). Based on the Quake III Arena GPL Source Code (id         }
{  Software). Copyright (C) 1999-2005 Id Software, Inc. This unit is derived   }
{  from the Quake III Arena source code and is therefore available under the   }
{  GNU General Public License, version 2 or (at your option) any later         }
{  version.                                                                    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Cinematic.Session;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Console.Q3.Intf, DelphiDoom.Q3Host.Intf, DelphiDoom.Q3Host.Client.Intf,
  DelphiDoom.Quake3.Cinematic.Intf;

type
  /// <summary>What the cinematic of the client works with; the procedures may be nil</summary>
  TQ3CinematicSessionSettings = record
    /// <summary>The cinematics of the client (CIN_*), with OnDraw on the renderer</summary>
    Cinematics: IQ3HostCinematics;
    /// <summary>The arguments of the console of the client, which runs "cinematic"</summary>
    Arguments: IQ3CommandArguments;
    /// <summary>The variables of the client: nextmap</summary>
    CVars: IQ3CVarSystem;
    /// <summary>The command buffer of the client: nextmap goes at its end</summary>
    Buffer: IQ3CommandBuffer;
    /// <summary>Where the errors of a cinematic are printed</summary>
    Print: IQ3HostConsole;
    /// <summary>VM_Call( uivm, UI_SET_ACTIVE_MENU, UIMENU_NONE )</summary>
    CloseMenu: TProc;
    /// <summary>Con_Close</summary>
    CloseConsole: TProc;
    /// <summary>S_StopAllSounds</summary>
    StopSounds: TProc;
  end;

  /// <summary>
  ///   The cinematic of the "cinematic" command (CL_handle): played at 0, 0, 640, 480 with CIN_system, held on the last
  ///   frame with a second argument "1" (and for demoend.roq and end.roq), looped with "2". While it plays it has the
  ///   screen; at the end of the file, or when it is stopped, the screen is given back and the text of the variable
  ///   nextmap goes to the command buffer (then nextmap is emptied). An error of the file or of the renderer while it
  ///   plays is printed and stops it (the ERR_DROP of the C). Differences from the C: a file that is there but is not a
  ///   RoQ file does not close the menu (the C closes it and then finds the file is not a RoQ); the time is the clock
  ///   of the program, not com_timescale
  /// </summary>
  // stile-ok: S05 record dei parametri usato solo da questa classe
  TQ3CinematicSession = class(TInterfacedObject, IQ3CinematicScreen)
  strict private
    const
      CIN_SYSTEM = 1;
      CIN_LOOP = 2;
      CIN_HOLD = 4;
      SCREEN_WIDTH = 640;
      SCREEN_HEIGHT = 480;
    var
      FSettings: TQ3CinematicSessionSettings;
      FHandle: Integer;
      FPlaying: Boolean;
    procedure StopSounds;
    procedure Shutdown;
    procedure Fail(const AMessage: string);
  public
    /// <summary>EArgumentNilException without the cinematics, the arguments, the variables or the buffer</summary>
    constructor Create(const ASettings: TQ3CinematicSessionSettings);
    /// <summary>"cinematic &lt;file&gt; [1|2]" on the commands of the client</summary>
    procedure Register(const ACommands: IQ3CommandRegistry);
    /// <summary>CL_PlayCinematic_f, with the arguments of the console</summary>
    procedure PlayCommand;
    /// <inheritdoc/>
    function IsPlaying: Boolean;
    /// <inheritdoc/>
    procedure Run;
    /// <inheritdoc/>
    procedure Draw;
    /// <inheritdoc/>
    procedure Stop;
  end;

implementation

uses
  DelphiDoom.Cinematic.Types, DelphiDoom.Q3Render.Types, DelphiDoom.Q3Host.Types, DelphiDoom.Q3Host.Client.Types;

resourcestring
  SCinematicError = 'cinematic: %s';

const
  SNextMap: AnsiString = 'nextmap';

constructor TQ3CinematicSession.Create(const ASettings: TQ3CinematicSessionSettings);
begin
  inherited Create;
  if not Assigned(ASettings.Cinematics) then
    raise EArgumentNilException.Create('ASettings.Cinematics');
  if not Assigned(ASettings.Arguments) then
    raise EArgumentNilException.Create('ASettings.Arguments');
  if not Assigned(ASettings.CVars) then
    raise EArgumentNilException.Create('ASettings.CVars');
  if not Assigned(ASettings.Buffer) then
    raise EArgumentNilException.Create('ASettings.Buffer');
  FSettings := ASettings;
  FHandle := -1;
end;

procedure TQ3CinematicSession.Register(const ACommands: IQ3CommandRegistry);
begin
  ACommands.AddCommand('cinematic', PlayCommand);
end;

procedure TQ3CinematicSession.StopSounds;
begin
  if Assigned(FSettings.StopSounds) then
    FSettings.StopSounds();
end;

function TQ3CinematicSession.IsPlaying: Boolean;
begin
  Result := FPlaying;
end;

// RoQShutdown of a cinematic with alterGameState: the screen goes back (CA_DISCONNECTED) and nextmap runs
procedure TQ3CinematicSession.Shutdown;
var
  LNext: AnsiString;
begin
  FHandle := -1;
  if not FPlaying then
    Exit;
  FPlaying := False;
  LNext := FSettings.CVars.VariableString(SNextMap);
  if LNext <> '' then
  begin
    FSettings.Buffer.AddText(LNext + #10);
    FSettings.CVars.SetValueText(SNextMap, '');
  end;
end;

procedure TQ3CinematicSession.Fail(const AMessage: string);
begin
  if Assigned(FSettings.Print) then
    FSettings.Print.Print(AnsiString(Format(SCinematicError, [AMessage]) + #10));
  Stop;
end;

procedure TQ3CinematicSession.PlayCommand;
var
  LName, LMode: AnsiString;
  LBits: Integer;
begin
  if FPlaying then
    Stop;
  LName := FSettings.Arguments.Argv(1);
  LMode := FSettings.Arguments.Argv(2);
  LBits := CIN_SYSTEM;
  if ((LMode <> '') and (LMode[1] = '1')) or SameText(string(LName), 'demoend.roq') or
    SameText(string(LName), 'end.roq') then
    LBits := LBits or CIN_HOLD;
  if (LMode <> '') and (LMode[1] = '2') then
    LBits := LBits or CIN_LOOP;
  StopSounds;
  try
    FHandle := FSettings.Cinematics.Play(LName, 0, 0, SCREEN_WIDTH, SCREEN_HEIGHT, LBits);
  except
    // no free handle (CIN_HandleForVideo is fatal in the C)
    on E: EQ3HostException do
    begin
      FHandle := -1;
      if Assigned(FSettings.Print) then
        FSettings.Print.Print(AnsiString(Format(SCinematicError, [E.Message]) + #10));
    end;
  end;
  if FHandle < 0 then
    Exit;
  // CIN_PlayCinematic with CIN_system: the menu closes, the client is CA_CINEMATIC, the console closes
  if Assigned(FSettings.CloseMenu) then
    FSettings.CloseMenu();
  FPlaying := True;
  if Assigned(FSettings.CloseConsole) then
    FSettings.CloseConsole();
end;

procedure TQ3CinematicSession.Run;
var
  LStatus: Integer;
begin
  if FHandle < 0 then
    Exit;
  try
    LStatus := FSettings.Cinematics.Run(FHandle);
  except
    on E: ECinematicException do
    begin
      Fail(E.Message);
      Exit;
    end;
  end;
  // the end of the file of a cinematic that is not held: the handle is free again
  if LStatus = Q3_FMV_EOF then
    Shutdown;
end;

procedure TQ3CinematicSession.Draw;
begin
  if FHandle < 0 then
    Exit;
  try
    FSettings.Cinematics.Draw(FHandle);
  except
    on E: ECinematicException do
      Fail(E.Message);
    on E: EQ3RenderException do
      Fail(E.Message);
  end;
end;

procedure TQ3CinematicSession.Stop;
begin
  if FHandle < 0 then
    Exit;
  FSettings.Cinematics.Stop(FHandle);
  StopSounds;
  Shutdown;
end;

end.
