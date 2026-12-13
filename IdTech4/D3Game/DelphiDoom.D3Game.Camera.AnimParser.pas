{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the reader of .md5camera                  }
{                                                                              }
{  Port of Doom 3 (id Software): idCameraAnim::LoadAnim (game\Camera.cpp)      }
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
unit DelphiDoom.D3Game.Camera.AnimParser;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.Camera.Types;

type
  /// <summary>
  ///   Reads a .md5camera with the lexer of idLib (flags LEXFL_ALLOWPATHNAMES, LEXFL_NOSTRINGESCAPECHARS and
  ///   LEXFL_NOSTRINGCONCAT, as the original)
  /// </summary>
  TD3CameraAnimParser = class
  public
    /// <summary>A malformed file is an <c>EIdLexerException</c> with the file name and the line</summary>
    class function Parse(const AText, AName: AnsiString): TD3CameraAnimData; static;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Text.Types, DelphiDoom.IdLib.Text.Token, DelphiDoom.IdLib.Text.Lexer,
  DelphiDoom.MathCore.Float.CQuat;

const
  // renderer\Model.h
  SMd5VersionString = 'MD5Version';
  MD5_CAMERA_VERSION = 10;
  SInvalidVersion = 'Invalid version %d.  Should be version %d';
  SInvalidFrames = 'Invalid number of frames: %d';
  SInvalidFrameRate = 'Invalid framerate: %d';
  SInvalidNumCuts = 'Invalid number of camera cuts: %d';
  SInvalidCut = 'Invalid camera cut';

class function TD3CameraAnimParser.Parse(const AText, AName: AnsiString): TD3CameraAnimData;
var
  LLexer: TIdLexer;
  LToken: TIdToken;
  LVersion: Integer;
  LNumFrames: Integer;
  LNumCuts: Integer;
  LIndex: Integer;
  LTriple: array[0..2] of Single;
begin
  Result := Default(TD3CameraAnimData);
  LToken := nil;
  LLexer := TIdLexer.Create(LEXFL_ALLOWPATHNAMES or LEXFL_NOSTRINGESCAPECHARS or LEXFL_NOSTRINGCONCAT);
  try
    LLexer.LoadMemory(AText, AName);
    LToken := TIdToken.Create;

    LLexer.ExpectTokenString(SMd5VersionString);
    LVersion := LLexer.ParseInt;
    if LVersion <> MD5_CAMERA_VERSION then
      LLexer.Error(SInvalidVersion, [LVersion, MD5_CAMERA_VERSION]);

    // skip the commandline
    LLexer.ExpectTokenString('commandline');
    LLexer.ReadToken(LToken);

    LLexer.ExpectTokenString('numFrames');
    LNumFrames := LLexer.ParseInt;
    if LNumFrames <= 0 then
      LLexer.Error(SInvalidFrames, [LNumFrames]);

    LLexer.ExpectTokenString('frameRate');
    Result.FrameRate := LLexer.ParseInt;
    if Result.FrameRate <= 0 then
      LLexer.Error(SInvalidFrameRate, [Result.FrameRate]);

    LLexer.ExpectTokenString('numCuts');
    LNumCuts := LLexer.ParseInt;
    if (LNumCuts < 0) or (LNumCuts > LNumFrames) then
      LLexer.Error(SInvalidNumCuts, [LNumCuts]);

    LLexer.ExpectTokenString('cuts');
    LLexer.ExpectTokenString('{');
    SetLength(Result.Cuts, LNumCuts);
    for LIndex := 0 to LNumCuts - 1 do
    begin
      Result.Cuts[LIndex] := LLexer.ParseInt;
      if (Result.Cuts[LIndex] < 1) or (Result.Cuts[LIndex] >= LNumFrames) then
        LLexer.Error(SInvalidCut, []);
    end;
    LLexer.ExpectTokenString('}');

    LLexer.ExpectTokenString('camera');
    LLexer.ExpectTokenString('{');
    SetLength(Result.Frames, LNumFrames);
    for LIndex := 0 to LNumFrames - 1 do
    begin
      LLexer.Parse1DMatrix(3, LTriple);
      Result.Frames[LIndex].T := TIdVec3.Create(LTriple[0], LTriple[1], LTriple[2]);
      LLexer.Parse1DMatrix(3, LTriple);
      Result.Frames[LIndex].Q := TIdCQuat.Create(LTriple[0], LTriple[1], LTriple[2]);
      Result.Frames[LIndex].Fov := LLexer.ParseFloat;
    end;
    LLexer.ExpectTokenString('}');
  finally
    LToken.Free;
    LLexer.Free;
  end;
end;

end.
