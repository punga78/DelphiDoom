{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.ObjectList.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>The list of the actors (objarray): the player and the score box first, the others as they are made</summary>
  IKeenObjectList = interface
    /// <summary>Returns the number of objects in use.</summary>
    ['{6B0DA9F1-2E57-4C38-B4A6-91F3D87C5E02}']
    function GetCount: Integer;
    /// <summary>Returns a newly allocated object.</summary>
    function GetNew: PKeenObject;
    /// <summary>Returns the player object.</summary>
    function GetPlayer: PKeenObject;
    /// <summary>Returns the score object.</summary>
    function GetScoreObj: PKeenObject;
    /// <summary>Returns the first object of the list.</summary>
    function GetFirst: PKeenObject;
    /// <summary>Returns the object in the given slot.</summary>
    function GetObject(ASlot: Integer): PKeenObject;
    /// <summary>InitObjArray: every actor is free; the player and the score box get the first two places</summary>
    procedure Init;
    /// <summary>
    ///   GetNewObj: a free place at the end of the list, cleared and active. If the list is full the dummy
    ///   actor, that nothing uses (AUseDummy), or an EKeenException
    /// </summary>
    function GetNewObj(AUseDummy: Boolean): PKeenObject;
    /// <summary>RemoveObj: the actor leaves the list and the refresh manager; its link to the next is not touched</summary>
    procedure RemoveObj(AGone: PKeenObject);
    /// <summary>The actor after AObject, nil at the end of the list</summary>
    function NextOf(AObject: PKeenObject): PKeenObject;
    /// <summary>Number of objects in use.</summary>
    property Count: Integer read GetCount;
    /// <summary>"new" of the C: the last actor that GetNewObj gave</summary>
    property New: PKeenObject read GetNew;
    /// <summary>Player object.</summary>
    property Player: PKeenObject read GetPlayer;
    /// <summary>Score object.</summary>
    property ScoreObj: PKeenObject read GetScoreObj;
    /// <summary>The player: the list starts with it</summary>
    property First: PKeenObject read GetFirst;
    /// <summary>Object in the given slot.</summary>
    property Objects[ASlot: Integer]: PKeenObject read GetObject; default;
  end;

implementation

end.
