{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idStaticEntity (func_static)              }
{                                                                              }
{  Port of Doom 3 (id Software): game\Misc.h, Misc.cpp (idStaticEntity: Spawn, }
{  Think, Fade, Hide, Show, Event_Activate), the colour of game\Entity.cpp and }
{  the shader parameters of idGameEdit::ParseSpawnArgsToRenderEntity. Save,    }
{  Restore, the snapshots, ShowEditingDialog and the gui of Think are not      }
{  ported.                                                                     }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.StaticEntity;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec4, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.Local;

const
  /// <summary>The number of the shader parameters of a render entity (MAX_ENTITY_SHADER_PARMS)</summary>
  D3_MAX_SHADER_PARMS = 12;
  /// <summary>SHADERPARM_RED, GREEN, BLUE and ALPHA are the first four</summary>
  D3_SHADERPARM_RED = 0;
  D3_SHADERPARM_GREEN = 1;
  D3_SHADERPARM_BLUE = 2;
  D3_SHADERPARM_ALPHA = 3;
  /// <summary>SHADERPARM_TIMEOFFSET</summary>
  D3_SHADERPARM_TIMEOFFSET = 4;
  /// <summary>The parameter that <c>activate</c> sets to 1 or 0 (SHADERPARM_DIVERSITY's number)</summary>
  D3_SHADERPARM_ACTIVE = 5;
  /// <summary>SHADERPARM_MODE</summary>
  D3_SHADERPARM_MODE = 7;

type
  /// <summary>
  ///   idStaticEntity: the entity of a <c>func_static</c>. It is solid if the <c>solid</c> key says so and it is not
  ///   hidden; one that is <c>inline</c> (its geometry was merged in the map) only hides. <c>activate</c> shows or
  ///   hides it if it has a <c>hide</c> key. The shader parameters of its render entity are kept here: nothing is
  ///   drawn, but a script or a target reads and changes them.
  /// </summary>
  TD3StaticEntity = class(TD3Entity)
  strict private
    FSpawnTime: Integer;
    FActive: Boolean;
    FFadeFrom: TIdVec4;
    FFadeTo: TIdVec4;
    FFadeStart: Integer;
    FFadeEnd: Integer;
    FRunGui: Boolean;
    FShaderParms: array[0..D3_MAX_SHADER_PARMS - 1] of Single;
    procedure ReadShaderParms;
    procedure SpawnStatic;
    function IsInline: Boolean;
    function GameTime: Integer;
    procedure EventActivate;
  public
    /// <summary>An entity of the world, white and not fading</summary>
    constructor Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller = nil);
    /// <summary>idStaticEntity::Spawn (the spawn of idEntity runs first)</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>The <c>EVENT</c> lines: <c>activate</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
    /// <summary>
    ///   Declares <c>idStaticEntity</c> (superclass <c>idEntity</c>) with its events. It is not in
    ///   <c>TD3WorldClasses</c>, so that the numbers of the types of the golden files stay: call it before
    ///   <c>TD3ClassSystem.Init</c>.
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const AGame: TD3GameLocal); static;
    /// <summary>idEntity::Think, then the fade of the colour (there is no gui to run)</summary>
    procedure Think; override;
    /// <summary>idStaticEntity::Fade: the colour goes from the current one to <c>ATo</c> in that many seconds</summary>
    procedure Fade(const ATo: TIdVec4; const AFadeTime: Single);
    /// <summary>idStaticEntity::Hide: also not solid</summary>
    procedure Hide; override;
    /// <summary>idStaticEntity::Show: solid again if the <c>solid</c> key says so</summary>
    procedure Show; override;
    /// <summary>idEntity::GetColor: the first four shader parameters</summary>
    function GetColor: TIdVec4;
    /// <summary>idEntity::SetColor</summary>
    procedure SetColor(const AColor: TIdVec4);
    /// <summary>renderEntity.shaderParms[ index ]</summary>
    function GetShaderParm(const AIndex: Integer): Single;
    /// <summary>The time of the spawn or of the last <c>activate</c></summary>
    property SpawnTime: Integer read FSpawnTime;
    /// <summary>Each <c>activate</c> turns it on or off</summary>
    property Active: Boolean read FActive;
    /// <summary>The <c>runGui</c> key: the entity thinks from its spawn</summary>
    property RunGui: Boolean read FRunGui;
  end;

implementation

uses
  DelphiDoom.Scanner.IdDict, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.DoomScript.Types,
  DelphiDoom.DoomScript.EventDef, DelphiDoom.Collision.Types, DelphiDoom.D3Game.Types;

const
  D3_STATIC_CLASS_NAME = 'idStaticEntity';
  D3_PARTICLE_EXTENSION: AnsiString = '.prt';
  // RandomInt( 32767 ) of the time offset of the particles
  D3_PARTICLE_OFFSETS = 32767;
  // idMath::M_SEC2MS and M_MS2SEC
  D3_SEC2MS: Single = 1000.0;
  D3_MS2SEC: Single = 0.001;

constructor TD3StaticEntity.Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller);
begin
  inherited Create(AWorld, AEventCanceller);
  FFadeFrom := TIdVec4.Create(1, 1, 1, 1);
  FFadeTo := TIdVec4.Create(1, 1, 1, 1);
end;

class procedure TD3StaticEntity.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  DeclareEvents(AClasses.Declare(D3_STATIC_CLASS_NAME, D3_ENTITY_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3StaticEntity.Create(LGame, LGame);
    end, TD3StaticEntity.SpawnClass), AEvents);
end;

class procedure TD3StaticEntity.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3StaticEntity(ATarget).EventActivate;
    end);
end;

class procedure TD3StaticEntity.SpawnClass(const AInstance: TD3Class);
begin
  TD3StaticEntity(AInstance).SpawnStatic;
end;

procedure TD3StaticEntity.ReadShaderParms;
var
  LColor: TIdVec3;
  LIndex: Integer;
  LDefault: AnsiString;
begin
  SpawnArgs.GetVector('_color', '1 1 1', LColor);
  FShaderParms[D3_SHADERPARM_RED] := LColor.X;
  FShaderParms[D3_SHADERPARM_GREEN] := LColor.Y;
  FShaderParms[D3_SHADERPARM_BLUE] := LColor.Z;
  for LIndex := D3_SHADERPARM_ALPHA to D3_MAX_SHADER_PARMS - 1 do
  begin
    // only the alpha is 1 by default
    if LIndex = D3_SHADERPARM_ALPHA then
      LDefault := '1'
    else
      LDefault := '0';
    FShaderParms[LIndex] := SpawnArgs.GetFloat(AnsiString('shaderParm') + AnsiChar(Ord('0') + LIndex div 10)
      + AnsiChar(Ord('0') + LIndex mod 10), LDefault);
  end;
end;

function TD3StaticEntity.IsInline: Boolean;
var
  LWorldEntity: TD3Entity;
begin
  if SpawnArgs.GetBool('inline') then
    Exit(True);
  // the original dereferences a null world: here a map with no worldspawn inlines nothing
  LWorldEntity := World.GetWorldEntity;
  Result := Assigned(LWorldEntity) and LWorldEntity.SpawnArgs.GetBool('inlineAllStatics');
end;

function TD3StaticEntity.GameTime: Integer;
begin
  if Assigned(Game) then
    Result := Game.GetTime
  else
    Result := 0;
end;

procedure TD3StaticEntity.SpawnStatic;
var
  LModel: AnsiString;
begin
  ReadShaderParms;

  // an inline static model will not do anything at all
  if IsInline then
  begin
    Hide;
    Exit;
  end;

  if SpawnArgs.GetBool('solid') and not SpawnArgs.GetBool('hide') then
    GetPhysics.SetContents(CONTENTS_SOLID)
  else
    GetPhysics.SetContents(0);

  FSpawnTime := GameTime;
  FActive := False;

  LModel := SpawnArgs.GetString('model');
  // we want the parametric particles out of sync with each other (the draw is part of the sequence of the game)
  if (Pos(D3_PARTICLE_EXTENSION, LModel) > 0) and Assigned(Game) then
    FShaderParms[D3_SHADERPARM_TIMEOFFSET] := Game.RandomInt(D3_PARTICLE_OFFSETS);

  FFadeFrom := TIdVec4.Create(1, 1, 1, 1);
  FFadeTo := TIdVec4.Create(1, 1, 1, 1);
  FFadeStart := 0;
  FFadeEnd := 0;

  // NOTE: this should be used very rarely because it is expensive
  FRunGui := SpawnArgs.GetBool('runGui');
  if FRunGui then
    BecomeActive(D3_TH_THINK);
end;

procedure TD3StaticEntity.Think;
var
  LColor: TIdVec4;
  LFraction: Single;
  LTime: Integer;
begin
  inherited Think;
  if ((ThinkFlags and D3_TH_THINK) = 0) or (FFadeEnd <= 0) then
    Exit;
  LTime := GameTime;
  if LTime < FFadeEnd then
  begin
    LFraction := (LTime - FFadeStart) / (FFadeEnd - FFadeStart);
    LColor.Lerp(FFadeFrom, FFadeTo, LFraction);
  end
  else
  begin
    LColor := FFadeTo;
    FFadeEnd := 0;
    BecomeInactive(D3_TH_THINK);
  end;
  SetColor(LColor);
end;

procedure TD3StaticEntity.Fade(const ATo: TIdVec4; const AFadeTime: Single);
var
  LMilliseconds: Single;
begin
  FFadeFrom := GetColor;
  FFadeTo := ATo;
  FFadeStart := GameTime;
  // SEC2MS: idMath::FtoiFast rounds to the nearest
  LMilliseconds := AFadeTime * D3_SEC2MS;
  FFadeEnd := GameTime + Round(LMilliseconds);
  BecomeActive(D3_TH_THINK);
end;

procedure TD3StaticEntity.Hide;
begin
  inherited Hide;
  GetPhysics.SetContents(0);
end;

procedure TD3StaticEntity.Show;
begin
  inherited Show;
  if SpawnArgs.GetBool('solid') then
    GetPhysics.SetContents(CONTENTS_SOLID);
end;

procedure TD3StaticEntity.EventActivate;
var
  LKeyValue: TIdKeyValue;
  LSeconds: Single;
begin
  FSpawnTime := GameTime;
  FActive := not FActive;

  if SpawnArgs.FindKey('hide', LKeyValue) then
    if IsHidden then
      Show
    else
      Hide;

  LSeconds := FSpawnTime * D3_MS2SEC;
  FShaderParms[D3_SHADERPARM_TIMEOFFSET] := -LSeconds;
  FShaderParms[D3_SHADERPARM_ACTIVE] := Ord(FActive);
  // this change should be a good thing, it will automatically turn on lights etc. when triggered
  if FShaderParms[D3_SHADERPARM_MODE] <> 0 then
    FShaderParms[D3_SHADERPARM_MODE] := 0
  else
    FShaderParms[D3_SHADERPARM_MODE] := 1;
  // BecomeActive( TH_UPDATEVISUALS ) is not ported: nothing presents the entity, which would never leave the list
end;

function TD3StaticEntity.GetColor: TIdVec4;
begin
  Result := TIdVec4.Create(FShaderParms[D3_SHADERPARM_RED], FShaderParms[D3_SHADERPARM_GREEN],
    FShaderParms[D3_SHADERPARM_BLUE], FShaderParms[D3_SHADERPARM_ALPHA]);
end;

procedure TD3StaticEntity.SetColor(const AColor: TIdVec4);
begin
  FShaderParms[D3_SHADERPARM_RED] := AColor.X;
  FShaderParms[D3_SHADERPARM_GREEN] := AColor.Y;
  FShaderParms[D3_SHADERPARM_BLUE] := AColor.Z;
  FShaderParms[D3_SHADERPARM_ALPHA] := AColor.W;
end;

function TD3StaticEntity.GetShaderParm(const AIndex: Integer): Single;
begin
  Result := FShaderParms[AIndex];
end;

end.
