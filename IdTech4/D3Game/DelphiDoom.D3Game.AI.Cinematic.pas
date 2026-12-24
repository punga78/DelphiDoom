{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the sequence of the cinematics of idAI    }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI.cpp (the counting part of         }
{  idAI::PlayCinematic: num_cinematics, current_cinematic, the anim%d keys).   }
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
unit DelphiDoom.D3Game.AI.Cinematic;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>What idAI::PlayCinematic does with the next step of the sequence</summary>
  TD3CinematicStep = (
    /// <summary>The last animation has played: the AI hides and activates its targets</summary>
    Finished,
    /// <summary>The AI shows itself and plays the animation of <c>Current</c></summary>
    Play);

  /// <summary>
  ///   The cinematics of an idAI (<c>num_cinematics</c>): the number of the animation that plays, from 1, and the key
  ///   that names it (<c>anim1</c>, <c>anim2</c>...). After the last one the sequence starts again from the first.
  /// </summary>
  TD3AICinematic = class
  strict private
    FCount: Integer;
    FCurrent: Integer;
  public
    /// <summary>A sequence of <c>num_cinematics</c> animations; 0 = the AI is not a cinematic one</summary>
    constructor Create(const ACount: Integer);
    /// <summary>
    ///   The step of idAI::PlayCinematic: past the last animation the sequence is <c>Finished</c> and goes back to
    ///   0, otherwise the number of the animation grows by one and it is <c>Play</c>
    /// </summary>
    function Advance: TD3CinematicStep;
    /// <summary>The key of the spawn arguments that names the animation of the current step (<c>anim%d</c>)</summary>
    function AnimKey: AnsiString;
    /// <summary>idAI::num_cinematics</summary>
    property Count: Integer read FCount;
    /// <summary>
    ///   idAI::current_cinematic: 0 before the first animation and after the last; written by the restore of a save
    /// </summary>
    property Current: Integer read FCurrent write FCurrent;
  end;

implementation

uses
  System.SysUtils;

const
  SAnimKey = 'anim%d';

constructor TD3AICinematic.Create(const ACount: Integer);
begin
  inherited Create;
  FCount := ACount;
end;

function TD3AICinematic.Advance: TD3CinematicStep;
begin
  if FCurrent >= FCount then
  begin
    FCurrent := 0;
    Exit(TD3CinematicStep.Finished);
  end;
  Inc(FCurrent);
  Result := TD3CinematicStep.Play;
end;

function TD3AICinematic.AnimKey: AnsiString;
begin
  Result := AnsiString(Format(SAnimKey, [FCurrent]));
end;

end.
