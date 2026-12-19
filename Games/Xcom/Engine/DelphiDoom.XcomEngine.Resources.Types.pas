{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom engine library - what the states ask of the loaded game    }
{  data (the part of Mod of OpenXcom that the interface uses) Derived from     }
{  OpenXcom (the OpenXcom Developers), available under the GNU General Public  }
{  License, version 3 or (at your option) any later version; see               }
{  Games\Xcom\Formats\README.md for the license of this unit                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomEngine.Resources.Types;

{$I DelphiDoom.XcomEngine.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomSurface.Surface, DelphiDoom.XcomSurface.Font, DelphiDoom.XcomEngine.Types,
  DelphiDoom.XcomEngine.RuleInterface;

type
  /// <summary>One entry of the "musics" of the rulesets (RuleMusic): its type, file name, place in the CAT and volume</summary>
  TXcomMusicRule = record
    /// <summary>The key of the music (GMSTORY, GMGEO1...)</summary>
    MusicType: string;
    /// <summary>RuleMusic::getName: the name of the file in SOUND (without extension)</summary>
    Name: string;
    /// <summary>The position in ADLIB.CAT/GM.CAT; MaxInt when the music is not in the original files</summary>
    CatPos: Integer;
    /// <summary>The volume the Adlib music is normalized to (0.76 by default)</summary>
    Normalization: Single;
  end;

implementation

end.
