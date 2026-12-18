{******************************************************************************}
{                                                                              }
{  DelphiDoom: serializer library - the factory: the composition root          }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Serializer.Factory;

{$I DelphiDoom.Serializer.inc}

interface

uses
  DelphiDoom.Serializer.Intf,
  DelphiDoom.Serializer.SerializerStateResolver.Intf, DelphiDoom.Serializer.DiskRecordWriter.Intf, DelphiDoom.Serializer.SerializerFactory.Intf, DelphiDoom.Serializer.DiskLayouts.Intf, DelphiDoom.Serializer.SerializerPlayerResolver.Intf, DelphiDoom.Serializer.SerializerMobjResolver.Intf;

type
  /// <summary>The only place that knows the classes behind ISerializer</summary>
  TSerializerFactory = class(TInterfacedObject, ISerializerFactory)
  strict private
    FStates: ISerializerStateResolver;
    FMobjs: ISerializerMobjResolver;
    FPlayers: ISerializerPlayerResolver;
  public
    /// <summary>The resolvers are shared by all the serializers that the factory makes</summary>
    constructor Create(const AStates: ISerializerStateResolver; const AMobjs: ISerializerMobjResolver;
      const APlayers: ISerializerPlayerResolver);
    /// <summary>
    /// Makes a serializer with an empty field table that shares the resolvers of the factory.
    /// </summary>
    function CreateSerializer: ISerializer;
    /// <summary>The layouts on disk of the records that are saved raw (issue #40)</summary>
    class function CreateDiskLayouts: IDiskLayouts; static;
    /// <summary>The copies of the raw records while a game is being saved</summary>
    class function CreateDiskRecordWriter: IDiskRecordWriter; static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Serializer.DiskLayouts, DelphiDoom.Serializer.DiskRecordWriter, DelphiDoom.Serializer.FieldCodec, DelphiDoom.Serializer.RecordSerializer;

{ TSerializerFactory }

constructor TSerializerFactory.Create(const AStates: ISerializerStateResolver;
  const AMobjs: ISerializerMobjResolver; const APlayers: ISerializerPlayerResolver);
begin
  inherited Create;
  if not Assigned(AStates) then
    raise EArgumentNilException.Create('AStates');
  if not Assigned(AMobjs) then
    raise EArgumentNilException.Create('AMobjs');
  if not Assigned(APlayers) then
    raise EArgumentNilException.Create('APlayers');
  FStates := AStates;
  FMobjs := AMobjs;
  FPlayers := APlayers;
end;

function TSerializerFactory.CreateSerializer: ISerializer;
begin
  Result := TRecordSerializer.Create(TSerializerFieldCodec.Create(FStates, FMobjs, FPlayers));
end;

class function TSerializerFactory.CreateDiskLayouts: IDiskLayouts;
begin
  Result := TDiskLayouts.Create;
end;

class function TSerializerFactory.CreateDiskRecordWriter: IDiskRecordWriter;
begin
  Result := TDiskRecordWriter.Create;
end;

end.
