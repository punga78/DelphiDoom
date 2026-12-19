{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts of the user interface and of the    }
{  game around the levels                                                       }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.SaveSlots.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.UserTypes, DelphiDoom.Keen.Intf, DelphiDoom.Keen.Video.Intf, DelphiDoom.Keen.WorkingMap.Intf,
  DelphiDoom.Keen.GameHooks.Intf;

type
  /// <summary>The seven saved games of the control panel (Games[] of id_us.c and the files SAVEGMn.KDR)</summary>
  IKeenSaveSlots = interface
    /// <summary>Returns the slot with the given index.</summary>
    ['{7F2C4A18-E6B0-4D93-A571-3C8E90D2B6F4}']
    function GetSlot(AIndex: Integer): TKeenSaveSlot;
    /// <summary>Sets the slot with the given index.</summary>
    procedure SetSlot(AIndex: Integer; const AValue: TKeenSaveSlot);
    /// <summary>USL_CheckSavedGames: which files are there with a good header; the others are "Empty"</summary>
    procedure Check;
    /// <summary>
    ///   Writes the file of a slot: the header with the name of the slot and what AHooks.SaveGame writes. False,
    ///   and no file, if the disk or the game refuse
    /// </summary>
    function Save(AIndex: Integer; const AHooks: IKeenGameHooks): Boolean;
    /// <summary>
    ///   Reads the file of a slot: the header (the name of the slot becomes the one of the file) and then
    ///   AHooks.LoadGame. False, with the reason in AError, if the file is not there or not good
    /// </summary>
    function Load(AIndex: Integer; const AHooks: IKeenGameHooks; out AError: AnsiString): Boolean;
    /// <summary>Slot with the given index.</summary>
    property Slots[AIndex: Integer]: TKeenSaveSlot read GetSlot write SetSlot;
  end;

implementation

end.
