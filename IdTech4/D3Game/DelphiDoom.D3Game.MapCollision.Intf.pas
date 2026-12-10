{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the collision of the map that is loaded   
}
{                                                                              }
{  Written for this repository (the original asks collisionModelManager).      
}
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.MapCollision.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.MapFile.Map;

type
  /// <summary><c>collisionModelManager->LoadMap</c> and <c>FreeMap</c></summary>
  ID3MapCollision = interface
    ['{7C1E9A54-3B08-4D62-A1F7-58D4C0B96E23}']
    /// <summary>The collision models of the map, in place of the ones of the map before</summary>
    procedure LoadMap(const AMap: TMapFile);
    /// <summary>Frees the models; harmless with none loaded</summary>
    procedure FreeMap;
  end;

implementation

end.
