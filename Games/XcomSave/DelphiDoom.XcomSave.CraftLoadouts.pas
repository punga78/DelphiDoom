{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom saved game library - the saved equipments of the crafts    }
{  (a comfort that OpenXcom does not have, issue 213)                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomSave.CraftLoadouts;

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Yaml.Intf, DelphiDoom.XcomMod.NodeReader,
  DelphiDoom.XcomSave.NodeWriter, DelphiDoom.XcomSave.ItemContainer;

type
  /// <summary>
  ///   Nine slots, each with the items (and vehicles) that a craft carried when it was saved. They belong to the
  ///   saved game, so every base and craft can use them. They are written under a key of their own, only when a
  ///   slot is used: OpenXcom ignores it (and drops it when it saves)
  /// </summary>
  TXcomCraftLoadouts = class
  public
    const
      SLOT_COUNT = 9;
      NODE_NAME = 'delphiDoomCraftLoadouts';
  strict private
    FSlots: TObjectList<TXcomItemContainer>;
    function SlotOf(ASlot: Integer): TXcomItemContainer;
  public
    /// <summary>All the slots empty</summary>
    constructor Create;
    /// <summary>Frees the slots</summary>
    destructor Destroy; override;
    /// <summary>Replaces what a slot (1..9) has with a copy of the items; no item empties the slot</summary>
    procedure Store(ASlot: Integer; AItems: TXcomItemContainer);
    /// <summary>The items of a slot (1..9), owned by the loadouts; nil when the slot is empty</summary>
    function Items(ASlot: Integer): TXcomItemContainer;
    /// <summary>Reads the slots of the document of a saved game; a slot out of range is skipped</summary>
    procedure Load(const ADocument: IYamlNode);
    /// <summary>Writes the used slots into the document of a saved game (nothing when all are empty)</summary>
    procedure Save(const ADocument: IYamlNode);
  end;

implementation

const
  SBadSlot = 'Xcom: a craft loadout slot goes from 1 to 9';
  SNoItems = 'AItems';

{ TXcomCraftLoadouts }

constructor TXcomCraftLoadouts.Create;
var
  LIndex: Integer;
begin
  inherited Create;
  FSlots := TObjectList<TXcomItemContainer>.Create(True);
  for LIndex := 1 to SLOT_COUNT do
    FSlots.Add(TXcomItemContainer.Create);
end;

destructor TXcomCraftLoadouts.Destroy;
begin
  FSlots.Free;
  inherited Destroy;
end;

function TXcomCraftLoadouts.SlotOf(ASlot: Integer): TXcomItemContainer;
begin
  if (ASlot < 1) or (ASlot > SLOT_COUNT) then
    raise EArgumentOutOfRangeException.Create(SBadSlot);
  Result := FSlots[ASlot - 1];
end;

procedure TXcomCraftLoadouts.Store(ASlot: Integer; AItems: TXcomItemContainer);
var
  LSlot: TXcomItemContainer;
  LIndex: Integer;
begin
  if not Assigned(AItems) then
    raise EArgumentNilException.Create(SNoItems);
  LSlot := SlotOf(ASlot);
  LSlot.Contents.Clear;
  for LIndex := 0 to AItems.Contents.Count - 1 do
    LSlot.AddItem(AItems.Contents.Key(LIndex), AItems.Contents.Value(LIndex));
end;

function TXcomCraftLoadouts.Items(ASlot: Integer): TXcomItemContainer;
begin
  Result := SlotOf(ASlot);
  if Result.Contents.Count = 0 then
    Result := nil;
end;

procedure TXcomCraftLoadouts.Load(const ADocument: IYamlNode);
var
  LItem: IYamlNode;
  LSlot: Integer;
begin
  for LItem in TXcomNodeReader.Field(ADocument, NODE_NAME).Items do
  begin
    LSlot := TXcomNodeReader.ReadInteger(LItem, 'slot', 0);
    if (LSlot >= 1) and (LSlot <= SLOT_COUNT) then
      SlotOf(LSlot).Load(TXcomNodeReader.Field(LItem, 'items'));
  end;
end;

procedure TXcomCraftLoadouts.Save(const ADocument: IYamlNode);
var
  LNode: IYamlNode;
  LIndex: Integer;
begin
  for LIndex := 1 to SLOT_COUNT do
    if Assigned(Items(LIndex)) then
    begin
      LNode := TXcomNodeWriter.NewMap;
      TXcomNodeWriter.SetInteger(LNode, 'slot', LIndex);
      TXcomNodeWriter.SetNode(LNode, 'items', Items(LIndex).Save);
      TXcomNodeWriter.PushBack(ADocument, NODE_NAME, LNode);
    end;
end;

end.
