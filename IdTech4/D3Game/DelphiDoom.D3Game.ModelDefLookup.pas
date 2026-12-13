{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - what the frame commands of a model name   }
{                                                                              }
{  Port of Doom 3 (id Software): the lookups of idDeclModelDef::ParseAnim      }
{  (game\anim\Anim_Blend.cpp, idAnim::AddFrameCommand).                        }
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
unit DelphiDoom.D3Game.ModelDefLookup;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Decl.Intf, DelphiDoom.DoomScript.Machine, DelphiDoom.Models.Anim.Intf;

type
  /// <summary>
  ///   <c>IModelDefGameLookup</c> over the script machine and the declarations. Like the original, asking for a skin,
  ///   an effect or a sound that has no declaration makes a default one.
  /// </summary>
  TD3ModelDefLookup = class(TInterfacedObject, IModelDefGameLookup)
  strict private
    FFinder: IDeclFinder;
    FMachine: TDoomScriptMachine;
  public
    /// <summary>The machine is not owned and must outlive the lookup</summary>
    constructor Create(const AFinder: IDeclFinder; const AMachine: TDoomScriptMachine);
    /// <summary>gameLocal.program.FindFunction</summary>
    function FindScriptFunction(const AName: AnsiString): Boolean;
    /// <summary>idEventDef::FindEvent and its number of arguments</summary>
    function FindEvent(const AName: AnsiString; out AArgumentCount: Integer): Boolean;
    /// <summary>declManager->FindSkin</summary>
    function FindSkin(const AName: AnsiString): Boolean;
    /// <summary>declManager->FindType( DECL_FX, name )</summary>
    function FindFx(const AName: AnsiString): Boolean;
    /// <summary>gameLocal.FindEntityDef( name, false )</summary>
    function FindEntityDef(const AName: AnsiString): Boolean;
    /// <summary>declManager->FindSound( name )->GetState() == DS_DEFAULTED</summary>
    function IsSoundDefaulted(const AName: AnsiString): Boolean;
  end;

implementation

uses
  DelphiDoom.Decl.Types, DelphiDoom.DoomScript.EventDef;

constructor TD3ModelDefLookup.Create(const AFinder: IDeclFinder; const AMachine: TDoomScriptMachine);
begin
  inherited Create;
  FFinder := AFinder;
  FMachine := AMachine;
end;

function TD3ModelDefLookup.FindScriptFunction(const AName: AnsiString): Boolean;
begin
  Result := Assigned(FMachine.ScriptProgram.FindFunction(AName));
end;

function TD3ModelDefLookup.FindEvent(const AName: AnsiString; out AArgumentCount: Integer): Boolean;
var
  LEvent: TDoomScriptEventDef;
begin
  AArgumentCount := 0;
  LEvent := FMachine.Events.FindEvent(AName);
  Result := Assigned(LEvent);
  if Result then
    AArgumentCount := LEvent.GetNumArgs;
end;

function TD3ModelDefLookup.FindSkin(const AName: AnsiString): Boolean;
begin
  Result := Assigned(FFinder.FindType(DECL_SKIN, AName));
end;

function TD3ModelDefLookup.FindFx(const AName: AnsiString): Boolean;
begin
  Result := Assigned(FFinder.FindType(DECL_FX, AName));
end;

function TD3ModelDefLookup.FindEntityDef(const AName: AnsiString): Boolean;
begin
  Result := Assigned(FFinder.FindType(DECL_ENTITYDEF, AName, False));
end;

function TD3ModelDefLookup.IsSoundDefaulted(const AName: AnsiString): Boolean;
var
  LSound: IDecl;
begin
  LSound := FFinder.FindType(DECL_SOUND, AName);
  Result := Assigned(LSound) and (LSound.GetState = dsDefaulted);
end;

end.
