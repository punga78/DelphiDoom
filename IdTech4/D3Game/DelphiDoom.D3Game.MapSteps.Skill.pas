{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the map steps with the skill written to   }
{  its cvar                                                                    }
{                                                                              }
{  Port of Doom 3 (id Software): game\Game_local.cpp (SetSkill).               }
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
unit DelphiDoom.D3Game.MapSteps.Skill;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Math, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.SkillCVar.Intf;

type
  /// <summary>
  ///   <c>ID3MapSteps</c> that does <c>SetSkill</c> (the skill between 0 and 3, written to <c>g_skill</c>) and leaves
  ///   the other steps to another. The inner object may not count its references (the script bridge): release the
  ///   decorator before it.
  /// </summary>
  TD3SkillMapSteps = class(TInterfacedObject, ID3MapSteps)
  strict private
    FInner: ID3MapSteps;
    FSkill: ID3SkillCVar;
  public
    /// <summary>Over the steps of the other parts and the cvar of the skill</summary>
    constructor Create(const AInner: ID3MapSteps; const ASkill: ID3SkillCVar);
    /// <summary>idGameLocal::SetSkill</summary>
    procedure SetSkill(const ASkill: Integer);
    /// <summary>Of the inner steps</summary>
    procedure CacheDictionaryMedia(const ADict: TIdDict);
    /// <summary>Of the inner steps</summary>
    procedure SpreadLocations;
    /// <summary>Of the inner steps</summary>
    procedure RandomizeInitialSpawns;
    /// <summary>Of the inner steps</summary>
    procedure SetSkipSpecular(const AValue: Boolean);
    /// <summary>Of the inner steps</summary>
    procedure ServiceEvents;
  end;

implementation

const
  LOWEST_SKILL = 0;
  HIGHEST_SKILL = 3;

constructor TD3SkillMapSteps.Create(const AInner: ID3MapSteps; const ASkill: ID3SkillCVar);
begin
  inherited Create;
  FInner := AInner;
  FSkill := ASkill;
end;

procedure TD3SkillMapSteps.SetSkill(const ASkill: Integer);
begin
  FSkill.SetSkillValue(EnsureRange(ASkill, LOWEST_SKILL, HIGHEST_SKILL));
end;

procedure TD3SkillMapSteps.CacheDictionaryMedia(const ADict: TIdDict);
begin
  FInner.CacheDictionaryMedia(ADict);
end;

procedure TD3SkillMapSteps.SpreadLocations;
begin
  FInner.SpreadLocations;
end;

procedure TD3SkillMapSteps.RandomizeInitialSpawns;
begin
  FInner.RandomizeInitialSpawns;
end;

procedure TD3SkillMapSteps.SetSkipSpecular(const AValue: Boolean);
begin
  FInner.SetSkipSpecular(AValue);
end;

procedure TD3SkillMapSteps.ServiceEvents;
begin
  FInner.ServiceEvents;
end;

end.
