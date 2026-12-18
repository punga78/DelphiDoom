{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the declaration of the cameras            }
{                                                                              }
{  Port of Doom 3 (id Software): the CLASS_DECLARATION lines of game\Camera.cpp}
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
unit DelphiDoom.D3Game.Camera.Classes;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.DoomScript.EventDef, DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassSystem,
  DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Local;

type
  /// <summary>
  ///   Declares <c>idCamera</c> (abstract), <c>idCameraView</c> and <c>idCameraAnim</c>. They are not in
  ///   <c>TD3WorldClasses</c>, so that the numbers of the types of the golden files stay.
  /// </summary>
  TD3CameraClasses = class
  public
    /// <summary>Call it before <c>TD3ClassSystem.Init</c>; the files are those the animations are read from</summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal; const AFiles: IIdLibFileSystem); static;
  end;

implementation

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Camera.View,
  DelphiDoom.D3Game.Camera.Anim;

class procedure TD3CameraClasses.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal; const AFiles: IIdLibFileSystem);
var
  LGame: TD3GameLocal;
  LFiles: IIdLibFileSystem;
  LSetAttachments: TDoomScriptEventDef;
begin
  LGame := AGame;
  LFiles := AFiles;
  LSetAttachments := ARegistry.Define('<getattachments>');
  AClasses.Declare('idCamera', 'idEntity', nil, TD3Entity.SpawnClass, True);
  TD3CameraView.DeclareEvents(AClasses.Declare('idCameraView', 'idCamera',
    function: TD3Class
    begin
      Result := TD3CameraView.Create(LGame, LSetAttachments, LGame);
    end, TD3CameraView.SpawnClass), AEvents, LSetAttachments);
  TD3CameraAnim.DeclareEvents(AClasses.Declare('idCameraAnim', 'idCamera',
    function: TD3Class
    begin
      Result := TD3CameraAnim.Create(LGame, LFiles, LGame);
    end, TD3CameraAnim.SpawnClass), AEvents, ARegistry);
end;

end.
