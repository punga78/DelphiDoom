{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the zone of the parity tools                           }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Parity.Zone;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Parity.Intf,
  DelphiDoom.Zone.Intf,
  DelphiDoom.Zone.Types;

type
  /// <summary>
  ///   The zone allocator of the engine when the parity tools may be on: while they are off every call goes
  ///   straight to the real allocator; when they are on the blocks that Allocate and Reallocate give are
  ///   cleared. The engine reads some memory that it never wrote (a texture with a patch that is not in the
  ///   WAD has holes, and a hole shows what the block held before), so two runs would draw other pixels
  /// </summary>
  TEngineParityZone = class(TInterfacedObject, IZoneAllocator)
  strict private
    FReal: IZoneAllocator;
    FSwitch: IParitySwitch;
  public
    /// <summary>
    ///   Wraps the real zone allocator AReal and the parity switch ASwitch. Raises EArgumentNilException if either is
    ///   nil.
    /// </summary>
    constructor Create(const AReal: IZoneAllocator; const ASwitch: IParitySwitch);
    /// <summary>
    ///   Allocates through the real allocator and, while the parity tools are active, zero fills the new block so two
    ///   runs read the same bytes from memory the engine never wrote.
    /// </summary>
    function Allocate(ASize: Integer; ATag: Integer; AUser: PPointer): Pointer;
    /// <summary>
    ///   Reallocates through the real allocator. While the parity tools are active the bytes added beyond the old
    ///   block size are zeroed; with the tools off it is a plain forward.
    /// </summary>
    function Reallocate(APointer: Pointer; ASize: Integer; ATag: Integer; AUser: PPointer): Pointer;
    /// <summary>
    ///   Frees the block with the real allocator, unchanged.
    /// </summary>
    procedure FreeBlock(APointer: Pointer);
    /// <summary>
    ///   Returns the size of the block as the real allocator reports it.
    /// </summary>
    function BlockSize(APointer: Pointer): Integer;
    /// <summary>
    ///   Changes the purge tag of the block through the real allocator, unchanged.
    /// </summary>
    procedure ChangeTag(APointer: Pointer; ATag: Integer);
    /// <summary>
    ///   Frees every block whose tag is between ALowTag and AHighTag through the real allocator and returns its
    ///   result.
    /// </summary>
    function FreeTags(ALowTag, AHighTag: Integer): Integer;
    /// <summary>
    ///   Forwards to the real allocator, which fixes the user pointers that point into the moved range starting at
    ///   AOldStart for AByteCount bytes so they follow ANewStart. Returns its result.
    /// </summary>
    function MoveUsers(AOldStart: Pointer; AByteCount: NativeInt; ANewStart: Pointer): Integer;
    /// <summary>
    ///   Runs the consistency check of the heap in the real allocator.
    /// </summary>
    procedure CheckHeap;
    /// <summary>
    ///   Runs the check of the user pointers in the real allocator.
    /// </summary>
    procedure CheckUsers;
    /// <summary>
    ///   Returns the usage statistics of the real allocator.
    /// </summary>
    function Statistics: TZoneStatistics;
    /// <summary>
    ///   Returns the text lines the real allocator produces to describe the blocks with tags from ALowTag to
    ///   AHighTag.
    /// </summary>
    function Describe(ALowTag, AHighTag: Integer): TArray<string>;
  end;

implementation

uses
  System.SysUtils;

{ TEngineParityZone }

constructor TEngineParityZone.Create(const AReal: IZoneAllocator; const ASwitch: IParitySwitch);
begin
  inherited Create;
  if not Assigned(AReal) then
    raise EArgumentNilException.Create('AReal');
  if not Assigned(ASwitch) then
    raise EArgumentNilException.Create('ASwitch');
  FReal := AReal;
  FSwitch := ASwitch;
end;

function TEngineParityZone.Allocate(ASize: Integer; ATag: Integer; AUser: PPointer): Pointer;
begin
  Result := FReal.Allocate(ASize, ATag, AUser);
  if (ASize > 0) and (Assigned(Result)) and FSwitch.IsActive then
    FillChar(Result^, ASize, 0);
end;

function TEngineParityZone.Reallocate(APointer: Pointer; ASize: Integer; ATag: Integer; AUser: PPointer): Pointer;
var
  LOldSize: Integer;
begin
  if not FSwitch.IsActive then
    Exit(FReal.Reallocate(APointer, ASize, ATag, AUser));
  LOldSize := 0;
  if Assigned(APointer) then
    LOldSize := FReal.BlockSize(APointer);
  Result := FReal.Reallocate(APointer, ASize, ATag, AUser);
  // the bytes after the old size are new
  if (Assigned(Result)) and (ASize > LOldSize) then
    FillChar((PByte(Result) + LOldSize)^, ASize - LOldSize, 0);
end;

procedure TEngineParityZone.FreeBlock(APointer: Pointer);
begin
  FReal.FreeBlock(APointer);
end;

function TEngineParityZone.BlockSize(APointer: Pointer): Integer;
begin
  Result := FReal.BlockSize(APointer);
end;

procedure TEngineParityZone.ChangeTag(APointer: Pointer; ATag: Integer);
begin
  FReal.ChangeTag(APointer, ATag);
end;

function TEngineParityZone.FreeTags(ALowTag, AHighTag: Integer): Integer;
begin
  Result := FReal.FreeTags(ALowTag, AHighTag);
end;

function TEngineParityZone.MoveUsers(AOldStart: Pointer; AByteCount: NativeInt; ANewStart: Pointer): Integer;
begin
  Result := FReal.MoveUsers(AOldStart, AByteCount, ANewStart);
end;

procedure TEngineParityZone.CheckHeap;
begin
  FReal.CheckHeap;
end;

procedure TEngineParityZone.CheckUsers;
begin
  FReal.CheckUsers;
end;

function TEngineParityZone.Statistics: TZoneStatistics;
begin
  Result := FReal.Statistics;
end;

function TEngineParityZone.Describe(ALowTag, AHighTag: Integer): TArray<string>;
begin
  Result := FReal.Describe(ALowTag, AHighTag);
end;

end.
