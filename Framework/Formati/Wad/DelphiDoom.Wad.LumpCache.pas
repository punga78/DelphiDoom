{******************************************************************************}
{                                                                              }
{  DelphiDoom: WAD library - cache of the lumps already read                   }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Wad.LumpCache;

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Wad.Intf;

type
  /// <summary>
  ///   Keeps the lumps already read. Static lumps stay until they are
  ///   released, Cache lumps until Purge (the engine calls it when it needs
  ///   memory). The reader is given by the constructor
  /// </summary>
  TLumpCache = class(TInterfacedObject, ILumpCache)
  private
    FReader: ILumpReader;
    FStatic: TDictionary<Integer, TBytes>;
    FCache: TDictionary<Integer, TBytes>;
  public
    /// <summary>
    /// Creates an empty cache over a reader.
    /// </summary>
    /// <remarks>Raises EArgumentNilException if AReader is nil.</remarks>
    constructor Create(const AReader: ILumpReader);
    destructor Destroy; override;
    /// <summary>
    /// Returns the number of cached lumps, Static and Cache together.
    /// </summary>
    function GetCachedCount: Integer;
    /// <summary>
    /// Returns the lump, reading it on the first request; later requests give the cached array.
    /// </summary>
    /// <param name="ALevel">Static keeps it until Release or Clear; asking Static for a lump cached as Cache promotes it.</param>
    function Lump(ALump: Integer; ALevel: TLumpCacheLevel): TBytes;
    /// <summary>
    /// Removes the lump from both levels.
    /// </summary>
    procedure Release(ALump: Integer);
    /// <summary>
    /// Drops all lumps held at Cache level; Static lumps stay.
    /// </summary>
    procedure Purge;
    /// <summary>
    /// Drops every lump, at both levels.
    /// </summary>
    procedure Clear;
  end;

implementation

{ TLumpCache }

constructor TLumpCache.Create(const AReader: ILumpReader);
begin
  inherited Create;
  if not Assigned(AReader) then
    raise EArgumentNilException.Create('AReader');
  FReader := AReader;
  FStatic := TDictionary<Integer, TBytes>.Create;
  FCache := TDictionary<Integer, TBytes>.Create;
end;

destructor TLumpCache.Destroy;
begin
  FCache.Free;
  FStatic.Free;
  inherited Destroy;
end;

function TLumpCache.GetCachedCount: Integer;
begin
  Result := FStatic.Count + FCache.Count;
end;

function TLumpCache.Lump(ALump: Integer; ALevel: TLumpCacheLevel): TBytes;
begin
  if FStatic.TryGetValue(ALump, Result) then
    Exit;
  if FCache.TryGetValue(ALump, Result) then
  begin
    // asked as Static now: it must not be purged
    if ALevel = TLumpCacheLevel.Static then
    begin
      FCache.Remove(ALump);
      FStatic.Add(ALump, Result);
    end;
    Exit;
  end;
  Result := FReader.ReadLump(ALump);
  if ALevel = TLumpCacheLevel.Static then
    FStatic.Add(ALump, Result)
  else
    FCache.Add(ALump, Result);
end;

procedure TLumpCache.Release(ALump: Integer);
begin
  FStatic.Remove(ALump);
  FCache.Remove(ALump);
end;

procedure TLumpCache.Purge;
begin
  FCache.Clear;
end;

procedure TLumpCache.Clear;
begin
  FStatic.Clear;
  FCache.Clear;
end;

end.
