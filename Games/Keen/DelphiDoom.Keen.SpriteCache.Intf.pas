{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.SpriteCache.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>
  ///   The sprites of the game with their shifted copies (CAL_CacheSprite): the sprite of the chunk
  ///   ASpriteChunk (STARTSPRITES and more) is made once and kept
  /// </summary>
  IKeenSpriteCache = interface
    /// <summary>Returns the sprite for the given sprite chunk.</summary>
    ['{C9150E7A-3D28-4B64-A1F7-0E8B92D6C345}']
    function GetSprite(ASpriteChunk: Integer): TKeenSprite;
    /// <summary>The line of the sprite table of the chunk (width, origin, shifts...)</summary>
    function GetEntry(ASpriteChunk: Integer): TKeenSpriteEntry;
  end;

implementation

end.
