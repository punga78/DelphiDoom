{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the navigation files of the map           }
{                                                                              }
{  Port of Doom 3 (id Software): game\Game_local.cpp (the aas list of Init,    }
{  LoadMap, GetAAS( name ) and SetAASAreaState).                               }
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
unit DelphiDoom.D3Game.AasMaps;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Geometry.Bounds, DelphiDoom.Aas.D3.Intf,
  DelphiDoom.D3Game.Intf,
  DelphiDoom.D3Game.Aas.Intf;

type
  /// <summary>
  ///   The navigators of the types of <c>aas_types</c>. The declaration is read at the first map (the original reads
  ///   it at <c>Init</c> and stops if it is missing; here a game without it simply has no navigation).
  /// </summary>
  TD3AasMaps = class(TInterfacedObject, ID3AasMaps)
  strict private
    FEntityDefs: ID3EntityDefs;
    FCreateNavigator: TFunc<IAasMapNavigator>;
    FNames: TList<AnsiString>;
    FNavigators: TList<IAasMapNavigator>;
    procedure ReadTypes;
  public
    /// <summary>No type is read yet</summary>
    /// <param name="AEntityDefs">where <c>aas_types</c> is; may be nil (no types)</param>
    /// <param name="ACreateNavigator">idAAS::Alloc</param>
    constructor Create(const AEntityDefs: ID3EntityDefs; const ACreateNavigator: TFunc<IAasMapNavigator>);
    /// <summary>Frees the navigators</summary>
    destructor Destroy; override;
    /// <summary>idAAS::Init of every type</summary>
    procedure Load(const AMapName: AnsiString; const AMapCrc: Cardinal);
    /// <summary>idAAS::Shutdown of every type</summary>
    procedure Unload;
    /// <summary>idGameLocal::GetAAS( name ): the names are compared with the case, as the original does</summary>
    function Find(const AName: AnsiString): IAasNavigator;
    /// <summary>idGameLocal::SetAASAreaState: idAAS::SetAreaState of every type, in the order of the declaration</summary>
    procedure SetAreaState(const ABounds: TGeoBounds; const AAreaContents: Integer; const AClosed: Boolean);
  end;

implementation

uses
  DelphiDoom.Scanner.IdDict;

const
  STypesDef = 'aas_types';
  STypePrefix = 'type';

constructor TD3AasMaps.Create(const AEntityDefs: ID3EntityDefs; const ACreateNavigator: TFunc<IAasMapNavigator>);
begin
  inherited Create;
  FEntityDefs := AEntityDefs;
  FCreateNavigator := ACreateNavigator;
  FNames := TList<AnsiString>.Create;
  FNavigators := TList<IAasMapNavigator>.Create;
end;

destructor TD3AasMaps.Destroy;
begin
  FreeAndNil(FNavigators);
  FreeAndNil(FNames);
  inherited Destroy;
end;

procedure TD3AasMaps.ReadTypes;
var
  LDef: ID3EntityDef;
  LIndex: Integer;
  LPair: TIdKeyValue;
begin
  if (FNames.Count > 0) or not Assigned(FEntityDefs) then
    Exit;
  LDef := FEntityDefs.FindEntityDef(STypesDef);
  if not Assigned(LDef) then
    Exit;
  LIndex := LDef.GetDict.MatchPrefix(STypePrefix);
  while LIndex >= 0 do
  begin
    if LDef.GetDict.TryGetKeyVal(LIndex, LPair) then
    begin
      FNames.Add(LPair.Value);
      FNavigators.Add(FCreateNavigator());
    end;
    LIndex := LDef.GetDict.MatchPrefix(STypePrefix, LIndex);
  end;
end;

procedure TD3AasMaps.Load(const AMapName: AnsiString; const AMapCrc: Cardinal);
var
  LIndex: Integer;
begin
  ReadTypes;
  // idStr::SetFileExtension of the name of the map, which has none here
  for LIndex := 0 to FNames.Count - 1 do
    FNavigators[LIndex].Init(AMapName + '.' + FNames[LIndex], AMapCrc);
end;

procedure TD3AasMaps.Unload;
var
  LNavigator: IAasMapNavigator;
begin
  for LNavigator in FNavigators do
    LNavigator.Shutdown;
end;

function TD3AasMaps.Find(const AName: AnsiString): IAasNavigator;
var
  LIndex: Integer;
begin
  Result := nil;
  for LIndex := 0 to FNames.Count - 1 do
    if FNames[LIndex] = AName then
    begin
      if Assigned(FNavigators[LIndex].GetSettings) then
        Result := FNavigators[LIndex];
      Break;
    end;
end;

procedure TD3AasMaps.SetAreaState(const ABounds: TGeoBounds; const AAreaContents: Integer; const AClosed: Boolean);
var
  LNavigator: IAasMapNavigator;
begin
  // idAASLocal::SetAreaState does nothing without a file
  for LNavigator in FNavigators do
    LNavigator.SetAreaState(ABounds, AAreaContents, AClosed);
end;

end.
