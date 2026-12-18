{******************************************************************************}
{                                                                              }
{  DelphiDoom: gui library - TGuiListGui, data for a listDef                   }
{                                                                              }
{  Port of ui\ListGUI.h, ListGUILocal.h and ListGUI.cpp (idListGUILocal, id     }
{  Software, GPL v3): a list of items with an id and a text that writes its    }
{  lines to the state of a gui (<c>name_item_N</c>) for a listDef.             }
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
unit DelphiDoom.Gui.ListGui;

interface

uses
  System.Generics.Collections, DelphiDoom.Gui.UserInterface;

type
  /// <summary>
  ///   idListGUILocal. The time of the refresh (<c>com_frameTime</c>) is <c>FrameTime</c>, set by the host. The gui is not
  ///   owned.
  /// </summary>
  TGuiListGui = class
  strict private
    FGui: TGuiUserInterface;
    FName: AnsiString;
    FWater: Integer;
    FItems: TList<AnsiString>;
    FIds: TList<Integer>;
    FStateUpdates: Boolean;
    FFrameTime: Integer;
    procedure StateChanged;
    function GetCount: Integer;
  public
    /// <summary>
    ///   Creates an empty list that is not attached to any gui; call <c>Config</c> before adding items. State
    ///   updates are on.
    /// </summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>
    ///   Attaches the list to <c>AGui</c> (not owned) under <c>AName</c>: the items are published as the
    ///   state variables <c>AName_item_N</c> of that gui.
    /// </summary>
    procedure Config(const AGui: TGuiUserInterface; const AName: AnsiString);
    /// <summary>Add: a new id appends an item, an id that exists replaces its text</summary>
    procedure Add(const AId: Integer; const AText: AnsiString);
    /// <summary>Push: the element count is the id</summary>
    procedure Push(const AText: AnsiString);
    /// <summary>Removes the item with that id and refreshes the gui; False if no item has the id.</summary>
    function Del(const AId: Integer): Boolean;
    /// <summary>
    ///   Removes every item; the gui is refreshed (the old <c>_item_N</c> variables are blanked) only if the
    ///   list is configured.
    /// </summary>
    procedure Clear;
    /// <summary>GetSelection: the id of the selected item (-1 if none) and its text</summary>
    function GetSelection(out AText: AnsiString; const ASel: Integer = 0): Integer;
    /// <summary>
    ///   Writes <c>AName_sel_0</c> in the gui state, the first selected row, and refreshes the gui. Needs a
    ///   configured list.
    /// </summary>
    procedure SetSelection(const ASel: Integer);
    /// <summary>
    ///   The number of selected rows, read from <c>AName_numsel</c> in the gui state (0 if unset). Needs a
    ///   configured list.
    /// </summary>
    function GetNumSelections: Integer;
    /// <summary>True once <c>Config</c> gave the list a gui (and until <c>Shutdown</c>).</summary>
    function IsConfigured: Boolean;
    /// <summary>
    ///   Turns the automatic publishing of the items on or off; turning it on publishes the items at once;
    ///   while it is off, changes to the list leave the gui state untouched.
    /// </summary>
    procedure SetStateChanges(const AEnable: Boolean);
    /// <summary>Detaches the gui and clears the list.</summary>
    procedure Shutdown;
    /// <summary>The number of items in the list.</summary>
    property Count: Integer read GetCount;
    /// <summary>
    ///   The time in milliseconds passed to the gui with each refresh (the <c>com_frameTime</c> of the
    ///   original); the host keeps it up to date.
    /// </summary>
    property FrameTime: Integer read FFrameTime write FFrameTime;
  end;

implementation

uses
  System.SysUtils;

constructor TGuiListGui.Create;
begin
  inherited Create;
  FItems := TList<AnsiString>.Create;
  FIds := TList<Integer>.Create;
  FStateUpdates := True;
end;

destructor TGuiListGui.Destroy;
begin
  FIds.Free;
  FItems.Free;
  inherited Destroy;
end;

function TGuiListGui.GetCount: Integer;
begin
  Result := FItems.Count;
end;

procedure TGuiListGui.Config(const AGui: TGuiUserInterface; const AName: AnsiString);
begin
  FGui := AGui;
  FName := AName;
end;

procedure TGuiListGui.StateChanged;
var
  LIndex: Integer;
begin
  if not FStateUpdates then
    Exit;
  for LIndex := 0 to FItems.Count - 1 do
    FGui.SetStateString(AnsiString(Format('%s_item_%d', [string(FName), LIndex])), FItems[LIndex]);
  for LIndex := FItems.Count to FWater - 1 do
    FGui.SetStateString(AnsiString(Format('%s_item_%d', [string(FName), LIndex])), '');
  FWater := FItems.Count;
  FGui.StateChanged(FFrameTime, False);
end;

procedure TGuiListGui.Add(const AId: Integer; const AText: AnsiString);
var
  LIndex: Integer;
begin
  LIndex := FIds.IndexOf(AId);
  if LIndex = -1 then
  begin
    FItems.Add(AText);
    FIds.Add(AId);
  end
  else
    FItems[LIndex] := AText;
  StateChanged;
end;

procedure TGuiListGui.Push(const AText: AnsiString);
begin
  FItems.Add(AText);
  FIds.Add(FIds.Count);
  StateChanged;
end;

function TGuiListGui.Del(const AId: Integer): Boolean;
var
  LIndex: Integer;
begin
  LIndex := FIds.IndexOf(AId);
  if LIndex = -1 then
    Exit(False);
  FIds.Delete(LIndex);
  FItems.Delete(LIndex);
  StateChanged;
  Result := True;
end;

procedure TGuiListGui.Clear;
begin
  FIds.Clear;
  FItems.Clear;
  if Assigned(FGui) then
    StateChanged;
end;

function TGuiListGui.GetNumSelections: Integer;
begin
  Result := FGui.GetStateInt(AnsiString(Format('%s_numsel', [string(FName)])));
end;

function TGuiListGui.GetSelection(out AText: AnsiString; const ASel: Integer): Integer;
var
  LSel: Integer;
begin
  AText := '';
  LSel := FGui.GetStateInt(AnsiString(Format('%s_sel_%d', [string(FName), ASel])), '-1');
  if (LSel = -1) or (LSel >= FIds.Count) then
    Exit(-1);
  AText := FGui.GetStateString(AnsiString(Format('%s_item_%d', [string(FName), LSel])), '');
  FGui.SetStateInt(AnsiString(Format('%s_selid_0', [string(FName)])), FIds[LSel]);
  Result := FIds[LSel];
end;

procedure TGuiListGui.SetSelection(const ASel: Integer);
begin
  FGui.SetStateInt(AnsiString(Format('%s_sel_0', [string(FName)])), ASel);
  StateChanged;
end;

function TGuiListGui.IsConfigured: Boolean;
begin
  Result := Assigned(FGui);
end;

procedure TGuiListGui.SetStateChanges(const AEnable: Boolean);
begin
  FStateUpdates := AEnable;
  StateChanged;
end;

procedure TGuiListGui.Shutdown;
begin
  FGui := nil;
  FName := '';
  Clear;
end;

end.
