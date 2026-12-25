{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the commands of the guis of the entities  }
{                                                                              }
{  Port of Doom 3 (id Software): idEntity::HandleGuiCommands                   }
{  (game\Entity.cpp).                                                          }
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
unit DelphiDoom.D3Game.EntityGuiCommands;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Text.Lexer, DelphiDoom.IdLib.Text.Token, DelphiDoom.D3Game.Entity;

type
  /// <summary>
  ///   idEntity::HandleGuiCommands: the commands a gui of an entity gives back (<c>activate</c>, <c>runScript</c>,
  ///   <c>play</c>, <c>setkeyval</c>, <c>setshaderparm</c>, <c>close</c>, <c>turkeyscore</c>, <c>print</c>), the
  ///   others to idEntity::HandleSingleGuiCommand of the entity that handles them, of the entity of the gui and of its
  ///   targets. In the original idPlayer calls it with the commands of the gui it looks at; the port has no caller
  ///   yet (the focus of the player on the guis is not ported)
  /// </summary>
  TD3EntityGuiCommands = class sealed
  strict private
    FGame: ID3EntityGame;
    FWorld: ID3EntityWorld;
    class function IsCommand(const AToken: TIdToken; const ACommand: AnsiString): Boolean; static;
    class procedure TurkeyScore(const AEntityGui: TD3Entity; const ALexer: TIdLexer); static;
    class procedure Delegate(const AEntity, AEntityGui: TD3Entity; const ALexer: TIdLexer;
      const AToken: TIdToken); static;
    procedure Activate(const AEntity, AEntityGui: TD3Entity; const ALexer: TIdLexer);
    procedure RunScript(const AEntityGui: TD3Entity; const ALexer: TIdLexer);
    procedure SetKeyValue(const ALexer: TIdLexer);
    procedure Print(const AEntity: TD3Entity; const ALexer: TIdLexer);
  public
    /// <summary>
    ///   The game (gameLocal: entities, events, functions, prints) and its world (gameLocal.Error); not owned.
    ///   EArgumentNilException when one of them is nil
    /// </summary>
    constructor Create(const AGame: ID3EntityGame; const AWorld: ID3EntityWorld);
    /// <summary>
    ///   The commands <c>ACommands</c> of a gui of AEntityGui handled by AEntity (the player in the original): true
    ///   if one of them is <c>close</c>. Nothing for nil entities or no commands. A <c>runScript</c> of a function
    ///   that is not there is an error of the game (ED3GameException)
    /// </summary>
    function Handle(const AEntity, AEntityGui: TD3Entity; const ACommands: AnsiString): Boolean;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Scanner.IdCNumbers, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Intf,
  DelphiDoom.D3Game.HudGui.Intf;

const
  SGuiCommandsName = 'guiCommands';
  SSeparator = ';';
  SScope = '::';
  SScoreKey = 'score';
  SExpectingFunctionName = 'Expecting function name following ''::'' in gui for entity ''%s''';
  SFunctionNotFound = 'Can''t find function ''%s'' for gui in entity ''%s''';
  SPrintFormat = 'ent gui 0x%x ''%s'': %s'#10;
  SActivateCommand = 'activate';
  SRunScriptCommand = 'runScript';
  SPlayCommand = 'play';
  SSetKeyValueCommand = 'setkeyval';
  SSetShaderParmCommand = 'setshaderparm';
  SCloseCommand = 'close';
  STurkeyScoreCommand = 'turkeyscore';
  SPrintCommand = 'print';

{ TD3EntityGuiCommands }

constructor TD3EntityGuiCommands.Create(const AGame: ID3EntityGame; const AWorld: ID3EntityWorld);
begin
  inherited Create;
  if not Assigned(AGame) then
    raise EArgumentNilException.Create('AGame');
  if not Assigned(AWorld) then
    raise EArgumentNilException.Create('AWorld');
  FGame := AGame;
  FWorld := AWorld;
end;

class function TD3EntityGuiCommands.IsCommand(const AToken: TIdToken; const ACommand: AnsiString): Boolean;
begin
  // idStr::Icmp
  Result := SameText(string(AToken.Text), string(ACommand));
end;

procedure TD3EntityGuiCommands.Activate(const AEntity, AEntityGui: TD3Entity; const ALexer: TIdLexer);
var
  LToken: TIdToken;
  LTargets: Boolean;
  LTarget: TD3Entity;
begin
  LTargets := True;
  LToken := TIdToken.Create;
  if ALexer.ReadToken(LToken) then
  begin
    if LToken.IsText(SSeparator) then
      ALexer.UnreadToken(LToken)
    else
      LTargets := False;
  end;
  if LTargets then
    AEntityGui.ActivateTargets(AEntity)
  else
  begin
    LTarget := FGame.FindEntity(LToken.Text);
    if Assigned(LTarget) then
    begin
      LTarget.Signal(D3_SIG_TRIGGER);
      LTarget.PostEventMS(FGame.GetEvents.Activate, 0, [TD3Entity.EntityArg(AEntity)]);
    end;
  end;
  AEntityGui.SetShaderParm(D3_SHADERPARM_MODE, 1);
end;

procedure TD3EntityGuiCommands.RunScript(const AEntityGui: TD3Entity; const ALexer: TIdLexer);
var
  LToken, LPart: TIdToken;
  LName: AnsiString;
  LFunctions: ID3SpawnFunctions;
begin
  LToken := TIdToken.Create;
  if not ALexer.ReadToken(LToken) then
    Exit;
  LName := LToken.Text;
  while ALexer.CheckTokenString(SScope) do
  begin
    LPart := TIdToken.Create;
    if not ALexer.ReadToken(LPart) then
      FWorld.Error(AnsiString(Format(SExpectingFunctionName, [string(AEntityGui.GetName)])));
    LName := LName + SScope + LPart.Text;
  end;
  // gameLocal.program.FindFunction, then a new idThread with DelayedStart( 0 )
  LFunctions := FGame.GetSpawnFunctions;
  if not Assigned(LFunctions) or not LFunctions.StartSpawnFunction(LName) then
    FWorld.Error(AnsiString(Format(SFunctionNotFound, [string(LName), string(AEntityGui.GetName)])));
end;

procedure TD3EntityGuiCommands.SetKeyValue(const ALexer: TIdLexer);
var
  LName, LKey, LValue: TIdToken;
  LTarget: TD3Entity;
begin
  LName := TIdToken.Create;
  LKey := TIdToken.Create;
  LValue := TIdToken.Create;
  if not (ALexer.ReadToken(LName) and ALexer.ReadToken(LKey) and ALexer.ReadToken(LValue)) then
    Exit;
  LTarget := FGame.FindEntity(LName.Text);
  if not Assigned(LTarget) then
    Exit;
  LTarget.SpawnArgs.SetValue(LKey.Text, LValue.Text);
  // UpdateVisuals: the presentation compares the parameters at every frame
  LTarget.UpdateChangeableSpawnArgs(nil);
end;

class procedure TD3EntityGuiCommands.TurkeyScore(const AEntityGui: TD3Entity; const ALexer: TIdLexer);
var
  LToken: TIdToken;
  LGui: ID3HudGui;
  LScore: Integer;
begin
  LToken := TIdToken.Create;
  if not ALexer.ReadToken(LToken) or not Assigned(AEntityGui.Guis) then
    Exit;
  LGui := AEntityGui.Guis.Guis[0];
  if not Assigned(LGui) then
    Exit;
  LScore := TIdCNumbers.Atoi(LGui.GetStateString(SScoreKey)) + TIdCNumbers.Atoi(LToken.Text);
  // the email "highScore" at 25000 points (inventory.turkeyScore) is not ported
  LGui.SetStateInt(SScoreKey, LScore);
end;

procedure TD3EntityGuiCommands.Print(const AEntity: TD3Entity; const ALexer: TIdLexer);
var
  LToken: TIdToken;
  LMessage: AnsiString;
begin
  LMessage := '';
  LToken := TIdToken.Create;
  while ALexer.ReadToken(LToken) do
  begin
    if LToken.IsText(SSeparator) then
    begin
      ALexer.UnreadToken(LToken);
      Break;
    end;
    LMessage := LMessage + LToken.Text;
  end;
  FGame.Printf(AnsiString(Format(SPrintFormat, [AEntity.EntityNumber, string(AEntity.GetName),
    string(LMessage)])));
end;

class procedure TD3EntityGuiCommands.Delegate(const AEntity, AEntityGui: TD3Entity; const ALexer: TIdLexer;
  const AToken: TIdToken);
var
  LIndex: Integer;
  LTarget: TD3Entity;
  LSkipped: TIdToken;
begin
  ALexer.UnreadToken(AToken);
  if AEntity.HandleSingleGuiCommand(AEntityGui, ALexer) then
    Exit;
  // not handled there: the entity of the gui or one of its targets (one target only, as the original says)
  if AEntityGui.HandleSingleGuiCommand(AEntityGui, ALexer) then
    Exit;
  for LIndex := 0 to AEntityGui.NumTargets - 1 do
  begin
    LTarget := AEntityGui.GetTarget(LIndex);
    if Assigned(LTarget) and LTarget.HandleSingleGuiCommand(AEntityGui, ALexer) then
      Exit;
  end;
  // not handled: the original prints it with DPrintf (developer only), then skips the token
  LSkipped := TIdToken.Create;
  ALexer.ReadToken(LSkipped);
end;

function TD3EntityGuiCommands.Handle(const AEntity, AEntityGui: TD3Entity; const ACommands: AnsiString): Boolean;
var
  LLexer: TIdLexer;
  LToken, LValue, LParm: TIdToken;
  LLength: Integer;
begin
  Result := False;
  if not Assigned(AEntity) or not Assigned(AEntityGui) or (ACommands = '') then
    Exit;
  LLexer := TIdLexer.Create;
  try
    LLexer.LoadMemory(ACommands, SGuiCommandsName);
    LToken := TIdToken.Create;
    while LLexer.ReadToken(LToken) do
    begin
      if LToken.IsText(SSeparator) then
        Continue;
      if IsCommand(LToken, SActivateCommand) then
        Activate(AEntity, AEntityGui, LLexer)
      else if IsCommand(LToken, SRunScriptCommand) then
        RunScript(AEntityGui, LLexer)
      else if IsCommand(LToken, SPlayCommand) then
      begin
        LValue := TIdToken.Create;
        if LLexer.ReadToken(LValue) then
          AEntityGui.StartSoundShader(LValue.Text, D3_SND_CHANNEL_ANY, 0, LLength);
      end
      else if IsCommand(LToken, SSetKeyValueCommand) then
        SetKeyValue(LLexer)
      else if IsCommand(LToken, SSetShaderParmCommand) then
      begin
        LParm := TIdToken.Create;
        LValue := TIdToken.Create;
        if LLexer.ReadToken(LParm) and LLexer.ReadToken(LValue) then
          AEntityGui.SetShaderParm(TIdCNumbers.Atoi(LParm.Text), TIdCNumbers.Atof(LValue.Text));
      end
      else if IsCommand(LToken, SCloseCommand) then
        Result := True
      else if IsCommand(LToken, STurkeyScoreCommand) then
        TurkeyScore(AEntityGui, LLexer)
      else if IsCommand(LToken, SPrintCommand) then
        Print(AEntity, LLexer)
      else
        Delegate(AEntity, AEntityGui, LLexer, LToken);
    end;
  finally
    LLexer.Free;
  end;
end;

end.
