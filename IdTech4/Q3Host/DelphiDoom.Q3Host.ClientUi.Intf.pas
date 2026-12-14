{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the contract of the ui of a client     }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): CL_InitUI,      }
{  CL_ShutdownUI, UI_GameCommand (cl_ui.c). Copyright (C) 1999-2005 Id         }
{  Software, Inc. This unit is derived from the Quake III Arena source code    }
{  and is therefore available under the GNU General Public License, version 2  }
{  or (at your option) any later version.                                      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.ClientUi.Intf;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  DelphiDoom.Qvm.Intf;

const
  /// <summary>uiMenuCommand_t: the menus UI_SET_ACTIVE_MENU opens (ui_public.h)</summary>
  Q3_UIMENU_NONE = 0;
  Q3_UIMENU_MAIN = 1;
  Q3_UIMENU_INGAME = 2;

type
  /// <summary>
  ///   The machine of ui.qvm over the host of its system calls. The composition root says where the file is and
  ///   which limits the machine has; a test gives a machine of its own
  /// </summary>
  TQ3UiLoader = reference to function(const AHost: IQvmHost): IQvmMachine;

  /// <summary>The ui of a client: the menus of ui.qvm. Without a running ui every call does nothing</summary>
  IQ3ClientUi = interface
    ['{7E4B1D92-6A3C-4F58-B0D7-29C5E8A1F364}']
    /// <summary>
    ///   CL_InitUI: a ui that was running goes first, the version is asked and UI_INIT runs. AInGameLoad is true
    ///   while the client is between the connection and the game
    /// </summary>
    procedure Start(AInGameLoad: Boolean);
    /// <summary>CL_ShutdownUI: the key catcher of the menus goes, UI_SHUTDOWN and the machine goes</summary>
    procedure Stop;
    /// <summary>True between a Start that worked and the Stop that follows</summary>
    function IsRunning: Boolean;
    /// <summary>True while a menu takes the keys and the mouse (KEYCATCH_UI)</summary>
    function IsActive: Boolean;
    /// <summary>UI_IS_FULLSCREEN: the menu that is up hides the game, which is then not drawn</summary>
    function IsFullscreen: Boolean;
    /// <summary>UI_REFRESH at the time of the clock: the menu is drawn; nothing without a menu up</summary>
    procedure Refresh;
    /// <summary>UI_SET_ACTIVE_MENU with one of the Q3_UIMENU values</summary>
    procedure OpenMenu(AMenu: Integer);
    /// <summary>
    ///   UI_DRAW_CONNECT_SCREEN: the picture of a connection that is going on; with AOverlay only its text, over
    ///   what is drawn already
    /// </summary>
    procedure DrawConnectScreen(AOverlay: Boolean);
    /// <summary>UI_KEY_EVENT: a key number of keycodes.h, or a character with K_CHAR_FLAG</summary>
    procedure KeyEvent(AKey: Integer; ADown: Boolean);
    /// <summary>UI_MOUSE_EVENT: how far the mouse moved</summary>
    procedure MouseEvent(ADeltaX, ADeltaY: Integer);
    /// <summary>UI_GameCommand: UI_CONSOLE_COMMAND on the line in the console arguments; True when the ui took it</summary>
    function ConsoleCommand: Boolean;
  end;

implementation

end.
