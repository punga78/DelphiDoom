{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 host library - the services of the menus of the session  }
{                                                                              }
{  Written for this repository: what TD3SessionMenu receives.                   }
{  Licensed under the GNU General Public License, version 2 or later.          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Host.SessionMenu.Types;

{$I DelphiDoom.D3Host.inc}

interface

uses
  System.SysUtils, DelphiDoom.Console.CmdSystem.Intf, DelphiDoom.D3Host.Intf, DelphiDoom.D3Host.Input.Intf,
  DelphiDoom.D3Host.SessionMenu.Intf;

type
  /// <summary>What the menus of the session use: the guis, the screen and the host are needed, the rest is optional</summary>
  TD3SessionMenuServices = record
    /// <summary>uiManager</summary>
    Guis: ID3SessionGuis;
    /// <summary>The 2D part of renderSystem</summary>
    Screen: ID3SessionScreen;
    /// <summary>The map state, the new game, the quit, the escape of the game, the language</summary>
    Host: ID3SessionMenuHost;
    /// <summary>The sound worlds; nil: no sound</summary>
    Sounds: ID3SessionSounds;
    /// <summary>cvarSystem (g_skill, ui_skin, mod_validSkins)</summary>
    CVars: ID3CVarServices;
    /// <summary>The values of the cvars (com_machineSpec, g_nightmare)</summary>
    Values: ID3CVarValues;
    /// <summary>cmdSystem->BufferCommandText</summary>
    Buffer: ICmdBuffer;
    /// <summary>common->DPrintf; nil: nothing is printed</summary>
    Printer: ID3Printer;
    /// <summary>usercmdGen->InhibitUsercmd; nil: not inhibited</summary>
    Usercmd: ID3UsercmdGenerator;
    /// <summary>idKeyInput::ExecKeyBinding of the F keys; nil: nothing</summary>
    Bindings: ID3KeyBindingExecutor;
    /// <summary>The files of the saves (the list, the descriptions, the deletes); nil: the list is always empty</summary>
    SaveFiles: ID3SessionSaveFiles;
    /// <summary>console->Active (the usercmd is inhibited while it is open); nil: no console</summary>
    ConsoleActive: TFunc<Boolean>;
  end;

implementation

end.
