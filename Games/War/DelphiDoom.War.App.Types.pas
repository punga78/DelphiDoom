{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - the contracts of the program Warcraft32           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.App.Types;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>Reads the messages of the window; False once the player has closed it</summary>
  TWarPump = reference to function: Boolean;

implementation

end.
