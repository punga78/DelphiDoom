{******************************************************************************}
{                                                                              }
{  DelphiDoom: serializer library - the layouts on disk of the raw records     }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Serializer.DiskLayouts;

{$I DelphiDoom.Serializer.inc}

interface

uses
  System.Generics.Collections,
  System.TypInfo,
  DelphiDoom.Serializer.DiskLayoutBuilder,
  DelphiDoom.Serializer.Intf,
  DelphiDoom.Serializer.DiskLayout.Intf, DelphiDoom.Serializer.DiskLayouts.Intf;

type
  /// <summary>
  ///   The layouts of the records of the saved games: each one is worked out the first time that it is
  ///   asked for and then kept. A description of a field given later throws away what was worked out
  /// </summary>
  TDiskLayouts = class(TInterfacedObject, IDiskLayouts)
  strict private
    FBuilder: TDiskLayoutBuilder;
    FLayouts: TDictionary<Pointer, IDiskLayout>;
    FDeclared: TList<Pointer>;
  public
    /// <summary>
    /// Creates the registry with no declared records and no cached layouts.
    /// </summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>
    /// Tells the builder that a field with an unnamed type is an array of ACount elements, and drops
    /// the cached layouts.
    /// </summary>
    procedure DescribeArray(const ARecord: Pointer; const AField: string; const AElement: Pointer;
      ACount: Integer);
    /// <summary>
    /// Adds the record type to the list that DescribeAll reports; declaring it twice has no effect.
    /// </summary>
    /// <exception cref="EArgumentNilException">ATypeInfo is nil.</exception>
    procedure Declare(const ATypeInfo: Pointer);
    /// <summary>
    /// Returns the layout of the record, building it on the first request and caching it.
    /// </summary>
    /// <exception cref="ESerializerException">The record cannot be understood (for example an unnamed
    /// array field).</exception>
    function LayoutOf(const ATypeInfo: Pointer): IDiskLayout;
    /// <summary>
    /// The Describe lines of every declared record in declaration order.
    /// </summary>
    /// <remarks>A record that cannot be understood contributes one line starting with ERROR instead of
    /// raising.</remarks>
    function DescribeAll: TArray<string>;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Serializer.Types;

{ TDiskLayouts }

constructor TDiskLayouts.Create;
begin
  inherited Create;
  FBuilder := TDiskLayoutBuilder.Create;
  FLayouts := TDictionary<Pointer, IDiskLayout>.Create;
  FDeclared := TList<Pointer>.Create;
end;

destructor TDiskLayouts.Destroy;
begin
  FDeclared.Free;
  FLayouts.Free;
  FBuilder.Free;
  inherited Destroy;
end;

procedure TDiskLayouts.DescribeArray(const ARecord: Pointer; const AField: string; const AElement: Pointer;
  ACount: Integer);
begin
  FBuilder.DescribeArray(PTypeInfo(ARecord), AField, PTypeInfo(AElement), ACount);
  FLayouts.Clear;
end;

procedure TDiskLayouts.Declare(const ATypeInfo: Pointer);
begin
  if not Assigned(ATypeInfo) then
    raise EArgumentNilException.Create('ATypeInfo');
  if not FDeclared.Contains(ATypeInfo) then
    FDeclared.Add(ATypeInfo);
end;

function TDiskLayouts.LayoutOf(const ATypeInfo: Pointer): IDiskLayout;
begin
  if FLayouts.TryGetValue(ATypeInfo, Result) then
    Exit;
  Result := FBuilder.Build(PTypeInfo(ATypeInfo));
  FLayouts.Add(ATypeInfo, Result);
end;

function TDiskLayouts.DescribeAll: TArray<string>;
var
  LTypeInfo: Pointer;
  LLines: TArray<string>;
begin
  Result := nil;
  for LTypeInfo in FDeclared do
  begin
    // a record that is not understood is told and the others follow: the list is read by a person
    try
      LLines := LayoutOf(LTypeInfo).Describe;
    except
      on E: ESerializerException do
        LLines := [Format('ERROR %s: %s', [string(PTypeInfo(LTypeInfo).Name), E.Message])];
    end;
    Result := Result + LLines;
  end;
end;

end.
