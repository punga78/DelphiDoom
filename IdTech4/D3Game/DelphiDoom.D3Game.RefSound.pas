{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - refSound_t (the sound keys of an entity)  }
{                                                                              }
{  Port of Doom 3 (id Software): game\Entity.cpp                               }
{  (idGameEdit::ParseSpawnArgsToRefSound). The values that only the mixing     }
{  reads (distances, volume, shakes, sound class) are not kept.                }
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
unit DelphiDoom.D3Game.RefSound;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Scanner.IdDict;

type
  /// <summary>The sound of an entity as its spawn arguments say it</summary>
  TD3RefSound = record
    /// <summary>The <c>s_shader</c> key; empty: no sound of its own</summary>
    Shader: AnsiString;
    /// <summary>The SSF_* bits of the <c>s_*</c> keys (the ones of the shader are added at the start)</summary>
    Flags: Integer;
    /// <summary><c>s_diversity</c>; below zero every start draws a random number</summary>
    Diversity: Single;
    /// <summary><c>s_waitfortrigger</c>: the sound does not start at the spawn</summary>
    WaitForTrigger: Boolean;
    /// <summary>idGameEdit::ParseSpawnArgsToRefSound</summary>
    class function Parse(const ASpawnArgs: TIdDict): TD3RefSound; static;
  end;

implementation

uses
  DelphiDoom.Decl.Sound.Types;

class function TD3RefSound.Parse(const ASpawnArgs: TIdDict): TD3RefSound;

  procedure AddFlag(const AKey: AnsiString; const AFlag: Integer; var AFlags: Integer);
  begin
    if ASpawnArgs.GetBool(AKey) then
      AFlags := AFlags or AFlag;
  end;

begin
  Result := Default(TD3RefSound);
  Result.Diversity := ASpawnArgs.GetFloat('s_diversity', '-1');
  Result.WaitForTrigger := ASpawnArgs.GetBool('s_waitfortrigger');
  AddFlag('s_omni', SSF_OMNIDIRECTIONAL, Result.Flags);
  AddFlag('s_looping', SSF_LOOPING, Result.Flags);
  AddFlag('s_occlusion', SSF_NO_OCCLUSION, Result.Flags);
  AddFlag('s_global', SSF_GLOBAL, Result.Flags);
  AddFlag('s_unclamped', SSF_UNCLAMPED, Result.Flags);
  Result.Shader := ASpawnArgs.GetString('s_shader');
end;

end.
