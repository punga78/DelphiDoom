{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - the overlay drawer                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  Port of TOverlayDrawer of psi_overlay.pas. The drawing code is the one of   }
{  the old class (the same pixels in the same order); what it read from the    }
{  engine (video, lumps, font, level time) comes from an IOverlayCanvas.       }
{                                                                              }
{******************************************************************************}
// The arithmetic of the fixed point steps of the stretched patch wraps on purpose
{$Q-}
{$R-}
unit DelphiDoom.ScriptHost.Overlay.Drawer;

interface

uses
  DelphiDoom.ScriptHost.Overlay.Intf,
  DelphiDoom.ScriptHost.Overlay.Types;

type
  /// <summary>
  ///   What scripts draw over the game: a list of things to draw for some tics (the "drawers"),
  ///   drawn into a 320x200 buffer of palette indexes, and the table that maps the pixels of the
  ///   screen to the pixels of that buffer. It is the class Overlay of the scripts (TOverlay)
  /// </summary>
  TOverlayDrawer = class(TObject)
  strict private
    FCanvas: IOverlayCanvas;
    FOverlayScreen: POverlayBuffer;
    FBackBuffer: POverlayBuffer;
    FOverlayLookup: POverlayLookup;
    FOverlayLookupSize: Integer;
    FFirstOverlayLookup: TOverlayIndexes;
    FLastOverlayLookup: TOverlayIndexes;
    FDrawers: POverlayDrawerRecordArray;
    FNumDrawers: Integer;
    FRealNumDrawers: Integer;
    FModified: Boolean;
    FLastDrawCount: Integer;
    FStart: Integer;
    FEnd: Integer;
    procedure Setup(const ACanvas: IOverlayCanvas);
    procedure CalcOverlayLookUp;
    procedure ClearScreen;
    procedure Grow;
    function NewDrawer(const AKind, ATicks: Integer): POverlayDrawerRecord;
    function PatchLump(const APatchName: string): Integer;
    procedure DrawPatch(const AX, AY: Integer; const ALump: Integer); overload;
    procedure DrawPatch(const AX, AY: Integer; const APatch: Pointer); overload;
    procedure DrawPatchStretched(const AX1, AY1, AX2, AY2: Integer; const ALump: Integer); overload;
    procedure DrawPatchStretched(const AX1, AY1, AX2, AY2: Integer; const APatch: Pointer); overload;
    procedure DrawPixel(const AX, AY: Integer; const ARed, AGreen, ABlue: Byte);
    procedure DrawRect(const AX1, AY1, AX2, AY2: Integer; const ARed, AGreen, ABlue: Byte);
    procedure DrawLine(const AX1, AY1, AX2, AY2: Integer; const ARed, AGreen, ABlue: Byte);
    procedure DrawText(const AText: string; const AAlign: Integer; const AX, AY: Integer);
    procedure DrawDrawer(const AIndex: Integer);
    procedure NotifyDrawSize(const AStart, AEnd: Integer);
    function BufferPosition(const AX, AY: Integer): Integer;
    class function OverlayUpperCase(const AText: string): string; static;
  public
    /// <summary>
    ///   The constructor that a script calls (TOverlay.Create): an overlay with no screen, whose
    ///   canvas has no patches and no font
    /// </summary>
    constructor Create; virtual;
    /// <summary>The overlay of the game, over the screen and the lumps of the canvas</summary>
    /// <exception cref="EArgumentNilException">If the canvas is nil</exception>
    constructor CreateWithCanvas(const ACanvas: IOverlayCanvas);
    destructor Destroy; override;
    /// <summary>Writes the drawers on a savegame (the count and the records) and moves the pointer past them</summary>
    procedure SaveToBuffer(var ABuffer: Pointer);
    /// <summary>Reads the drawers from a savegame and moves the pointer past them</summary>
    procedure LoadFromBuffer(var ABuffer: Pointer);
    /// <summary>The number of bytes that SaveToBuffer writes</summary>
    function SaveSize: Integer;
    /// <summary>Forgets every drawer and clears the buffer</summary>
    procedure Clear; virtual;
    /// <summary>
    /// Queues a patch to be drawn at a position in the 320x200 overlay.
    /// </summary>
    /// <param name="ATicks">How many tics it stays; a negative value ignores the call.</param>
    /// <param name="APatchName">Patch or sprite lump name; if no lump is found the call is ignored.</param>
    /// <param name="AX">Horizontal position in overlay pixels.</param>
    /// <param name="AY">Vertical position in overlay pixels.</param>
    procedure AddPatch(const ATicks: Integer; const APatchName: string; const AX, AY: Integer);
    /// <summary>
    /// Queues a patch scaled to fill a rectangle of the overlay.
    /// </summary>
    /// <param name="ATicks">How many tics it stays; a negative value ignores the call.</param>
    /// <param name="APatchName">Patch or sprite lump name; if no lump is found the call is ignored.</param>
    /// <param name="AX1">Left edge.</param>
    /// <param name="AY1">Top edge.</param>
    /// <param name="AX2">Right edge.</param>
    /// <param name="AY2">Bottom edge.</param>
    procedure AddPatchStretched(const ATicks: Integer; const APatchName: string;
      const AX1, AY1, AX2, AY2: Integer);
    /// <summary>
    /// Queues a single pixel of a given color.
    /// </summary>
    /// <param name="ATicks">How many tics it stays; a negative value ignores the call.</param>
    /// <param name="ARed">Red component.</param>
    /// <param name="AGreen">Green component.</param>
    /// <param name="ABlue">Blue component.</param>
    /// <param name="AX">Horizontal position.</param>
    /// <param name="AY">Vertical position.</param>
    procedure AddPixel(const ATicks: Integer; const ARed, AGreen, ABlue: Byte; const AX, AY: Integer);
    /// <summary>
    /// Queues a rectangle of a given color given by two corners.
    /// </summary>
    /// <param name="ATicks">How many tics it stays; a negative value ignores the call.</param>
    /// <param name="ARed">Red component.</param>
    /// <param name="AGreen">Green component.</param>
    /// <param name="ABlue">Blue component.</param>
    /// <param name="AX1">First corner X.</param>
    /// <param name="AY1">First corner Y.</param>
    /// <param name="AX2">Second corner X.</param>
    /// <param name="AY2">Second corner Y.</param>
    procedure AddRect(const ATicks: Integer; const ARed, AGreen, ABlue: Byte;
      const AX1, AY1, AX2, AY2: Integer);
    /// <summary>
    /// Queues a line of a given color between two points.
    /// </summary>
    /// <param name="ATicks">How many tics it stays; a negative value ignores the call.</param>
    /// <param name="ARed">Red component.</param>
    /// <param name="AGreen">Green component.</param>
    /// <param name="ABlue">Blue component.</param>
    /// <param name="AX1">Start X.</param>
    /// <param name="AY1">Start Y.</param>
    /// <param name="AX2">End X.</param>
    /// <param name="AY2">End Y.</param>
    procedure AddLine(const ATicks: Integer; const ARed, AGreen, ABlue: Byte;
      const AX1, AY1, AX2, AY2: Integer);
    /// <summary>
    /// Queues a text using the font of the canvas. Only a to z are turned into upper case before it
    /// is stored.
    /// </summary>
    /// <param name="ATicks">How many tics it stays; a negative value ignores the call.</param>
    /// <param name="AText">Text to draw.</param>
    /// <param name="AAlign">0 for left, 1 for right, 2 for center.</param>
    /// <param name="AX">Anchor X.</param>
    /// <param name="AY">Top Y.</param>
    procedure AddText(const ATicks: Integer; const AText: string; const AAlign: Integer;
      const AX, AY: Integer);
    /// <summary>
    /// Queues a text that starts at X.
    /// </summary>
    /// <param name="ATicks">How many tics it stays; a negative value ignores the call.</param>
    procedure AddLeftText(const ATicks: Integer; const AText: string; const AX, AY: Integer);
    /// <summary>
    /// Queues a text that ends at X.
    /// </summary>
    /// <param name="ATicks">How many tics it stays; a negative value ignores the call.</param>
    procedure AddRightText(const ATicks: Integer; const AText: string; const AX, AY: Integer);
    /// <summary>
    /// Queues a text centered on X.
    /// </summary>
    /// <param name="ATicks">How many tics it stays; a negative value ignores the call.</param>
    procedure AddCenterText(const ATicks: Integer; const AText: string; const AX, AY: Integer);
    /// <summary>Puts the overlay over the frame (nothing if no drawer is alive or nothing was drawn)</summary>
    procedure FlashToScreen;
    /// <summary>The lines of the screen that the overlay covers, from the top: for the OpenGL texture</summary>
    function GetOverlayHeight: Integer;
    /// <summary>Makes the table of the screen pixels again (the screen has a new size)</summary>
    procedure ReCalcOverlayLookUp;
    /// <summary>Clears the buffer and draws again every drawer that is alive, forgetting those that are over</summary>
    procedure DrawDrawers;
    /// <summary>True if the last DrawDrawers drew a different number of drawers than the one before</summary>
    property Modified: Boolean read FModified;
    /// <summary>The 320x200 buffer of palette indexes (0 is transparent)</summary>
    property OverlayScreen: POverlayBuffer read FOverlayScreen;
    /// <summary>
    /// Number of drawers currently queued.
    /// </summary>
    property NumDrawers: Integer read FNumDrawers;
  end;

implementation

uses
  System.Math,
  System.SysUtils,
  DelphiDoom.ScriptHost.Overlay.NullCanvas;

const
  OVR_GROWSTEP = 8;
  OVR_FRACUNIT = 65536;
  /// <summary>The offset of the first column of a patch: after the header</summary>
  OVR_COLUMNS_OFFSET = SizeOf(TOverlayPatchHeader);

type
  /// <summary>The patch of a lump, as Doom stores it, seen byte by byte</summary>
  TOverlayPatchView = record
    class function Column(const APatch: Pointer; const AIndex: Integer): POverlayPatchPost; static;
    class function Next(const AColumn: POverlayPatchPost): POverlayPatchPost; static;
    class function Pixels(const AColumn: POverlayPatchPost): PByte; static;
  end;

class function TOverlayPatchView.Column(const APatch: Pointer;
  const AIndex: Integer): POverlayPatchPost;
begin
  Result := POverlayPatchPost(PByte(APatch) +
    PInteger(PByte(APatch) + OVR_COLUMNS_OFFSET + AIndex * SizeOf(Integer))^);
end;

class function TOverlayPatchView.Next(const AColumn: POverlayPatchPost): POverlayPatchPost;
begin
  Result := POverlayPatchPost(PByte(AColumn) + AColumn.Length + 4);
end;

class function TOverlayPatchView.Pixels(const AColumn: POverlayPatchPost): PByte;
begin
  Result := PByte(AColumn) + 3;
end;

// the characters of the text that is stored: only a..z become upper case (as the old strupper)
class function TOverlayDrawer.OverlayUpperCase(const AText: string): string;
var
  LIndex: Integer;
  LChar: Char;
begin
  SetLength(Result, Length(AText));
  for LIndex := 1 to Length(AText) do
  begin
    LChar := AText[LIndex];
    if (LChar >= 'a') and (LChar <= 'z') then
      Dec(LChar, 32);
    Result[LIndex] := LChar;
  end;
end;

{ TOverlayDrawer }

constructor TOverlayDrawer.Create;
begin
  inherited Create;
  Setup(TOverlayNullCanvas.Create);
end;

constructor TOverlayDrawer.CreateWithCanvas(const ACanvas: IOverlayCanvas);
begin
  inherited Create;
  if not Assigned(ACanvas) then
    raise EArgumentNilException.Create('ACanvas');
  Setup(ACanvas);
end;

procedure TOverlayDrawer.Setup(const ACanvas: IOverlayCanvas);
begin
  FCanvas := ACanvas;
  GetMem(FOverlayScreen, OVERLAYSIZE);
  FBackBuffer := AllocMem(OVERLAYSIZE);
  FOverlayLookupSize := FCanvas.ScreenWidth * FCanvas.ScreenHeight * SizeOf(PByte);
  GetMem(FOverlayLookup, FOverlayLookupSize);
  CalcOverlayLookUp;
  GetMem(FDrawers, OVR_GROWSTEP * SizeOf(TOverlayDrawerRecord));
  FNumDrawers := 0;
  FRealNumDrawers := OVR_GROWSTEP;
  FStart := 0;
  FEnd := OVERLAYSIZE - 1;
  ClearScreen;
  FModified := False;
  FLastDrawCount := 0;
end;

destructor TOverlayDrawer.Destroy;
begin
  FreeMem(FDrawers);
  FreeMem(FOverlayLookup);
  FreeMem(FOverlayScreen);
  FreeMem(FBackBuffer);
  inherited;
end;

procedure TOverlayDrawer.CalcOverlayLookUp;
var
  LIndex: Integer;
  LX, LY: Integer;
  LWidth, LHeight: Integer;
  LTargetX, LTargetY: Integer;
  LPosition: Integer;
begin
  for LIndex := 0 to OVERLAYSIZE - 1 do
  begin
    FFirstOverlayLookup[LIndex] := MaxInt;
    FLastOverlayLookup[LIndex] := 0;
  end;
  LIndex := 0;
  LWidth := FCanvas.ScreenWidth;
  LHeight := FCanvas.ScreenHeight;
  for LY := 0 to LHeight - 1 do
  begin
    LTargetY := Trunc(LY / LHeight * OVERLAYHEIGHT);
    if LTargetY >= OVERLAYHEIGHT then
      LTargetY := OVERLAYHEIGHT - 1
    else if LTargetY < 0 then
      LTargetY := 0;
    for LX := 0 to LWidth - 1 do
    begin
      LTargetX := Trunc(LX / LWidth * OVERLAYWIDTH);
      if LTargetX >= OVERLAYWIDTH then
        LTargetX := OVERLAYWIDTH - 1
      else if LTargetX < 0 then
        LTargetX := 0;
      LPosition := BufferPosition(LTargetX, LTargetY);
      FOverlayLookup[LIndex] := @FOverlayScreen[LPosition];
      if FFirstOverlayLookup[LPosition] > LIndex then
        FFirstOverlayLookup[LPosition] := LIndex;
      if FLastOverlayLookup[LPosition] < LIndex then
        FLastOverlayLookup[LPosition] := LIndex;
      Inc(LIndex);
    end;
  end;
end;

procedure TOverlayDrawer.ReCalcOverlayLookUp;
begin
  FreeMem(FOverlayLookup);
  FOverlayLookupSize := FCanvas.ScreenWidth * FCanvas.ScreenHeight * SizeOf(PByte);
  GetMem(FOverlayLookup, FOverlayLookupSize);
  CalcOverlayLookUp;
end;

procedure TOverlayDrawer.SaveToBuffer(var ABuffer: Pointer);
var
  LSize: Integer;
begin
  PInteger(ABuffer)^ := FNumDrawers;
  ABuffer := PByte(ABuffer) + SizeOf(Integer);
  LSize := FNumDrawers * SizeOf(TOverlayDrawerRecord);
  if LSize > 0 then
    Move(FDrawers[0], ABuffer^, LSize);
  ABuffer := PByte(ABuffer) + LSize;
end;

procedure TOverlayDrawer.LoadFromBuffer(var ABuffer: Pointer);
var
  LSize: Integer;
begin
  FNumDrawers := PInteger(ABuffer)^;
  // a negative count would ask for a negative block
  if FNumDrawers < 0 then
    FNumDrawers := 0;
  ABuffer := PByte(ABuffer) + SizeOf(Integer);
  LSize := FNumDrawers * SizeOf(TOverlayDrawerRecord);
  ReallocMem(FDrawers, LSize);
  FRealNumDrawers := FNumDrawers;
  if LSize > 0 then
    Move(ABuffer^, FDrawers[0], LSize);
  ABuffer := PByte(ABuffer) + LSize;
  ClearScreen;
end;

function TOverlayDrawer.SaveSize: Integer;
begin
  Result := SizeOf(Integer) + FNumDrawers * SizeOf(TOverlayDrawerRecord);
end;

procedure TOverlayDrawer.Clear;
begin
  FNumDrawers := 0;
  ReallocMem(FDrawers, OVR_GROWSTEP * SizeOf(TOverlayDrawerRecord));
  FRealNumDrawers := OVR_GROWSTEP;
  ClearScreen;
end;

procedure TOverlayDrawer.ClearScreen;
begin
  if FStart <= FEnd then
    FillChar(FOverlayScreen[FStart], FEnd - FStart + 1, 0);
  FStart := OVERLAYSIZE;
  FEnd := -1;
end;

procedure TOverlayDrawer.Grow;
begin
  if FNumDrawers = FRealNumDrawers then
  begin
    ReallocMem(FDrawers, (FRealNumDrawers + OVR_GROWSTEP) * SizeOf(TOverlayDrawerRecord));
    FRealNumDrawers := FRealNumDrawers + OVR_GROWSTEP;
  end;
end;

function TOverlayDrawer.NewDrawer(const AKind, ATicks: Integer): POverlayDrawerRecord;
begin
  Grow;
  Result := @FDrawers[FNumDrawers];
  Inc(FNumDrawers);
  // the old class left the fields that a kind does not use as they were in memory
  FillChar(Result^, SizeOf(TOverlayDrawerRecord), 0);
  Result.Kind := AKind;
  Result.Tick := FCanvas.LevelTime + ATicks;
end;

procedure TOverlayDrawer.DrawPatch(const AX, AY: Integer; const ALump: Integer);
var
  LPatch: Pointer;
begin
  if ALump < 0 then
    Exit;

  LPatch := FCanvas.CachePatch(ALump);
  if Assigned(LPatch) then
    DrawPatch(AX, AY, LPatch);
end;

procedure TOverlayDrawer.DrawPatch(const AX, AY: Integer; const APatch: Pointer);
var
  LHeader: POverlayPatchHeader;
  LFirstX: Integer;
  LPosition: Integer;
  LDestinationTop: PByte;
  LWidth, LColumnIndex: Integer;
  LColumn: POverlayPatchPost;
  LDestination: PByte;
  LSource: PByte;
  LCount: Integer;
  LStart, LFinish, LCurrent: Integer;
  LDelta, LPreviousDelta: Integer;
  LTallPatch: Boolean;
begin
  LHeader := APatch;
  LFirstX := AX - LHeader.LeftOffset;
  LPosition := BufferPosition(LFirstX, AY - LHeader.TopOffset);

  LDestinationTop := PByte(FOverlayScreen) + LPosition;

  LColumnIndex := 0;
  LWidth := LHeader.Width;
  if LWidth = 0 then
    Exit;

  while LColumnIndex < LWidth do
  begin
    LColumn := TOverlayPatchView.Column(APatch, LColumnIndex);
    LDelta := 0;
    LTallPatch := False;
    // step through the posts in a column
    while LColumn.TopDelta <> $FF do
    begin
      LSource := TOverlayPatchView.Pixels(LColumn);
      LDelta := LDelta + LColumn.TopDelta;
      LDestination := LDestinationTop + LDelta * OVERLAYWIDTH;
      LCount := LColumn.Length;

      LStart := Integer(NativeInt(LDestination) - NativeInt(FOverlayScreen));
      LFinish := LStart + OVERLAYWIDTH * (LCount - 1);
      if ((LStart >= 0) and (LStart < OVERLAYSIZE)) or
         ((LFinish >= 0) and (LFinish < OVERLAYSIZE)) then
        if (LFirstX >= 0) and (LFirstX < OVERLAYWIDTH) then
        begin
          LCurrent := LStart;
          while LCount > 0 do
          begin
            if (LCurrent >= 0) and (LCurrent < OVERLAYSIZE) then
              LDestination^ := LSource^;
            Inc(LSource);
            Inc(LDestination, OVERLAYWIDTH);
            Inc(LCurrent, OVERLAYWIDTH);
            Dec(LCount);
          end;
          NotifyDrawSize(LStart, LFinish);
        end;
      if not LTallPatch then
      begin
        LPreviousDelta := LColumn.TopDelta;
        LColumn := TOverlayPatchView.Next(LColumn);
        if LColumn.TopDelta > LPreviousDelta then
          LDelta := 0
        else
          LTallPatch := True;
      end
      else
        LColumn := TOverlayPatchView.Next(LColumn);
    end;
    Inc(LColumnIndex);
    Inc(LFirstX);
    Inc(LDestinationTop);
  end;
end;

procedure TOverlayDrawer.DrawPatchStretched(const AX1, AY1, AX2, AY2: Integer; const ALump: Integer);
var
  LPatch: Pointer;
begin
  if ALump < 0 then
    Exit;

  LPatch := FCanvas.CachePatch(ALump);
  if Assigned(LPatch) then
    DrawPatchStretched(AX1, AY1, AX2, AY2, LPatch);
end;

procedure TOverlayDrawer.DrawPatchStretched(const AX1, AY1, AX2, AY2: Integer; const APatch: Pointer);
var
  LHeader: POverlayPatchHeader;
  LDestinationTop: PByte;
  LWidth, LColumnIndex: Integer;
  LColumn: POverlayPatchPost;
  LDestination: PByte;
  LSource: PByte;
  LCount: Integer;
  LStart, LFinish: Integer;
  LDelta, LPreviousDelta: Integer;
  LTallPatch: Boolean;
  LMinSize, LMaxSize: Integer;
  LFracXStep, LFracYStep: Integer;
  LFracX, LFracY: Integer;
  LScreenRows: POverlayRows;
  LBufferRows: POverlayRows;
  LX, LY: Integer;
  LXStep, LYStep: Integer;
  LValue: Byte;
begin
  if (AX1 = AX2) or (AY1 = AY2) then
    Exit;

  LHeader := APatch;
  LDestinationTop := PByte(FBackBuffer);

  LColumnIndex := 0;
  LWidth := LHeader.Width;
  if LWidth = 0 then
    Exit;

  LMaxSize := 0;
  LMinSize := OVERLAYSIZE;

  while LColumnIndex < LWidth do
  begin
    LColumn := TOverlayPatchView.Column(APatch, LColumnIndex);
    LDelta := 0;
    LTallPatch := False;
    // step through the posts in a column
    while LColumn.TopDelta <> $FF do
    begin
      LSource := TOverlayPatchView.Pixels(LColumn);
      LDelta := LDelta + LColumn.TopDelta;
      LDestination := LDestinationTop + LDelta * OVERLAYWIDTH;
      LCount := LColumn.Length;

      LStart := Integer(NativeInt(LDestination) - NativeInt(FBackBuffer));
      LFinish := LStart + OVERLAYWIDTH * (LCount - 1);
      if (LStart >= 0) and (LStart < OVERLAYSIZE) and
         (LFinish >= 0) and (LFinish < OVERLAYSIZE) then
      begin
        while LCount > 0 do
        begin
          LDestination^ := LSource^;
          Inc(LSource);
          Inc(LDestination, OVERLAYWIDTH);
          Dec(LCount);
        end;
        if LMaxSize < LFinish then
          LMaxSize := LFinish;
        if LMinSize > LStart then
          LMinSize := LStart;
      end;
      if not LTallPatch then
      begin
        LPreviousDelta := LColumn.TopDelta;
        LColumn := TOverlayPatchView.Next(LColumn);
        if LColumn.TopDelta > LPreviousDelta then
          LDelta := 0
        else
          LTallPatch := True;
      end
      else
        LColumn := TOverlayPatchView.Next(LColumn);
    end;
    Inc(LColumnIndex);
    Inc(LDestinationTop);
  end;

  if LMinSize > LMaxSize then
    Exit;

  LScreenRows := POverlayRows(FOverlayScreen);
  LBufferRows := POverlayRows(FBackBuffer);

  LFracXStep := (LHeader.Width * OVR_FRACUNIT) div (AX2 - AX1);
  LFracYStep := (LHeader.Height * OVR_FRACUNIT) div (AY2 - AY1);

  if AX1 < AX2 then
    LXStep := 1
  else
  begin
    LXStep := -1;
    LFracXStep := -LFracXStep;
  end;
  if AY1 < AY2 then
    LYStep := 1
  else
  begin
    LYStep := -1;
    LFracYStep := -LFracYStep;
  end;

  LFracY := 0;
  LY := AY1;
  while LY <> AY2 do
  begin
    if (LY >= 0) and (LY < OVERLAYHEIGHT) then
    begin
      LFracX := 0;
      LX := AX1;
      while LX <> AX2 do
      begin
        LValue := LBufferRows[LFracY div OVR_FRACUNIT, LFracX div OVR_FRACUNIT];
        if LValue <> 0 then
          if (LX >= 0) and (LX < OVERLAYWIDTH) then
            LScreenRows[LY, LX] := LValue;
        LFracX := LFracX + LFracXStep;
        LX := LX + LXStep;
      end;
    end;
    LFracY := LFracY + LFracYStep;
    LY := LY + LYStep;
  end;

  NotifyDrawSize(BufferPosition(Min(AX1, AX2), Min(AY1, AY2)), BufferPosition(Max(AX1, AX2), Max(AY1, AY2)));
  FillChar(FBackBuffer[LMinSize], LMaxSize - LMinSize + 1, 0);
end;

procedure TOverlayDrawer.DrawPixel(const AX, AY: Integer; const ARed, AGreen, ABlue: Byte);
var
  LPosition: Integer;
begin
  LPosition := BufferPosition(AX, AY);
  if (LPosition >= 0) and (LPosition < OVERLAYSIZE) then
  begin
    FOverlayScreen[LPosition] := FCanvas.FindColorIndex(ARed, AGreen, ABlue);
    NotifyDrawSize(LPosition, LPosition);
  end;
end;

procedure TOverlayDrawer.DrawRect(const AX1, AY1, AX2, AY2: Integer; const ARed, AGreen, ABlue: Byte);
var
  LPosition1: Integer;
  LPosition2: Integer;
  LPixel: PByte;
  LColor: Byte;
  LX, LY: Integer;
  LLeft, LRight, LTop, LBottom: Integer;
begin
  LColor := FCanvas.FindColorIndex(ARed, AGreen, ABlue);

  LLeft := EnsureRange(AX1, 0, OVERLAYWIDTH - 1);
  LRight := EnsureRange(AX2, 0, OVERLAYWIDTH - 1);
  // the old code clamped the rows with the width: a rectangle taller than the buffer wrote
  // past it (corrected, a test covers it)
  LTop := EnsureRange(AY1, 0, OVERLAYHEIGHT - 1);
  LBottom := EnsureRange(AY2, 0, OVERLAYHEIGHT - 1);
  for LY := LTop to LBottom do
  begin
    LPosition1 := BufferPosition(LLeft, LY);
    LPixel := @FOverlayScreen[LPosition1];
    for LX := LLeft to LRight do
    begin
      LPixel^ := LColor;
      Inc(LPixel);
    end;
  end;
  LPosition1 := BufferPosition(LLeft, LTop);
  LPosition2 := BufferPosition(LRight, LBottom);
  NotifyDrawSize(LPosition1, LPosition2);
end;

// Bresenham's Line Algorithm.  Byte, March 1988, pp. 249-253.
// Modified from http://www.efg2.com/Lab/Library/Delphi/Graphics/Bresenham.txt and tested.
procedure TOverlayDrawer.DrawLine(const AX1, AY1, AX2, AY2: Integer; const ARed, AGreen, ABlue: Byte);
var
  LColor: Byte;
  LPosition1: Integer;
  LPosition2: Integer;
  LPixel: PByte;
  LLeft, LRight, LTop, LBottom: Integer;
  LA, LB: Integer;           // displacements in x and y
  LD: Integer;              // decision variable
  LDiagonalIncrement: Integer;
  LDiagonalX: Integer;
  LNonDiagonalX: Integer;
  LDiagonalY: Integer;
  LNonDiagonalY: Integer;
  LI: Integer;              // loop index
  LNonDiagonalIncrement: Integer;
  LSwap: Integer;
  LX, LY: Integer;           // current x and y coordinates
begin
  LColor := FCanvas.FindColorIndex(ARed, AGreen, ABlue);
  LPosition1 := BufferPosition(AX1, AY1);
  LPosition2 := BufferPosition(AX2, AY2);
  NotifyDrawSize(LPosition1, LPosition2); // JVAL: Inaccurate, since we haven't check clipping yet

  // Special case - Horizontal line
  if AY1 = AY2 then
  begin
    if (AY1 >= 0) and (AY1 <= OVERLAYHEIGHT - 1) then
    begin
      LLeft := EnsureRange(AX1, 0, OVERLAYWIDTH - 1);
      LRight := EnsureRange(AX2, 0, OVERLAYWIDTH - 1);
      LPosition1 := BufferPosition(LLeft, AY1);
      LPixel := @FOverlayScreen[LPosition1];
      for LX := LLeft to LRight do
      begin
        LPixel^ := LColor;
        Inc(LPixel);
      end;
    end;
    Exit;
  end;

  // Special case - Verical line
  if AX1 = AX2 then
  begin
    if (AX1 >= 0) and (AX1 <= OVERLAYWIDTH - 1) then
    begin
      LTop := EnsureRange(AY1, 0, OVERLAYHEIGHT - 1);
      LBottom := EnsureRange(AY2, 0, OVERLAYHEIGHT - 1);
      LPosition1 := BufferPosition(AX1, LTop);
      LPixel := @FOverlayScreen[LPosition1];
      for LY := LTop to LBottom do
      begin
        LPixel^ := LColor;
        Inc(LPixel, OVERLAYWIDTH);
      end;
    end;
    Exit;
  end;

  LX := AX1;              // line starting point
  LY := AY1;
  // Determine drawing direction and step to the next pixel.
  LA := AX2 - AX1;         // difference in x dimension
  LB := AY2 - AY1;         // difference in y dimension
  // Determine whether end point lies to right or left of start point.
  if LA < 0 then         // drawing towards smaller x values?
  begin
    LA := -LA;            // make 'a' positive
    LDiagonalX := -1
  end
  else
    LDiagonalX := 1;

  // Determine whether end point lies above or below start point.
  if LB < 0 then         // drawing towards smaller x values?
  begin
    LB := -LB;            // make 'a' positive
    LDiagonalY := -1
  end
  else
    LDiagonalY := 1;

  // Identify octant containing end point.
  if LA < LB then
  begin
    LSwap := LA;
    LA := LB;
    LB := LSwap;
    LNonDiagonalX := 0;
    LNonDiagonalY := LDiagonalY
  end
  else
  begin
    LNonDiagonalX := LDiagonalX;
    LNonDiagonalY := 0
  end;

  LD := LB + LB - LA;       // initial value for d is 2*b - a
  LNonDiagonalIncrement := LB + LB; // set initial d increment values
  LDiagonalIncrement := LB + LB - LA - LA;
  for LI := 0 to LA do
  begin   /// draw the a+1 pixels
    LPosition1 := BufferPosition(LX, LY);
    // the old test was (x >= 0) and (y < OVERLAYSIZE): a line that went above the buffer or far
    // below it wrote outside of it (corrected, a test covers it)
    if (LX >= 0) and (LPosition1 >= 0) and (LPosition1 < OVERLAYSIZE) then
      FOverlayScreen[LPosition1] := LColor;
    if LD < 0 then       // is midpoint above the line?
    begin               // step nondiagonally
      LX := LX + LNonDiagonalX;
      LY := LY + LNonDiagonalY;
      LD := LD + LNonDiagonalIncrement  // update decision variable
    end
    else
    begin               // midpoint is above the line; step diagonally}
      LX := LX + LDiagonalX;
      LY := LY + LDiagonalY;
      LD := LD + LDiagonalIncrement
    end;
  end;
end;

procedure TOverlayDrawer.DrawText(const AText: string; const AAlign: Integer;
  const AX, AY: Integer);
var
  LIndex: Integer;
  LLength: Integer;
  LTextWidth: Integer;
  LPatch: Pointer;
  LFirstX: Integer;

  procedure CalcTextWidth;
  begin
    LIndex := 1;
    LTextWidth := 0;
    while LIndex <= LLength do
    begin
      LPatch := FCanvas.FontPatch(AText[LIndex]);
      if Assigned(LPatch) then
        LTextWidth := LTextWidth + POverlayPatchHeader(LPatch).Width + 1
      else
        LTextWidth := LTextWidth + 4;
      Inc(LIndex);
    end;
  end;

begin
  LLength := Length(AText);

  if AAlign = OVR_ALIGN_CENTER then
  begin
    CalcTextWidth;
    LFirstX := AX - LTextWidth div 2;
  end
  else if AAlign = OVR_ALIGN_RIGHT then
  begin
    CalcTextWidth;
    LFirstX := AX - LTextWidth;
  end
  else
    LFirstX := AX;

  LIndex := 1;
  while LIndex <= LLength do
  begin
    LPatch := FCanvas.FontPatch(AText[LIndex]);
    if Assigned(LPatch) then
    begin
      DrawPatch(LFirstX, AY, LPatch);
      LFirstX := LFirstX + (POverlayPatchHeader(LPatch).Width + 1);
    end
    else
      LFirstX := LFirstX + 4;
    Inc(LIndex);
  end;
end;

procedure TOverlayDrawer.DrawDrawer(const AIndex: Integer);
var
  LDrawer: POverlayDrawerRecord;
begin
  LDrawer := @FDrawers[AIndex];
  case LDrawer.Kind of
    OVR_DRAWTEXT:
      DrawText(string(LDrawer.TextParameter), LDrawer.Parameter1, LDrawer.X, LDrawer.Y);
    OVR_DRAWPATCH:
      DrawPatch(LDrawer.X, LDrawer.Y, LDrawer.Parameter1);
    OVR_DRAWPIXEL:
      DrawPixel(LDrawer.X, LDrawer.Y, LDrawer.Parameter1, LDrawer.Parameter2, LDrawer.Parameter3);
    OVR_DRAWRECT:
      DrawRect(LDrawer.X, LDrawer.Y, LDrawer.X2, LDrawer.Y2, LDrawer.Parameter1,
        LDrawer.Parameter2, LDrawer.Parameter3);
    OVR_DRAWLINE:
      DrawLine(LDrawer.X, LDrawer.Y, LDrawer.X2, LDrawer.Y2, LDrawer.Parameter1,
        LDrawer.Parameter2, LDrawer.Parameter3);
    OVR_DRAWPATCHSTRETCHED:
      DrawPatchStretched(LDrawer.X, LDrawer.Y, LDrawer.X2, LDrawer.Y2, LDrawer.Parameter1);
  else
    FCanvas.Warning(Format('TOverlayDrawer.DrawDrawer(): Unknown drawer type "%d"'#13#10,
      [LDrawer.Kind]));
  end;
end;

procedure TOverlayDrawer.NotifyDrawSize(const AStart, AEnd: Integer);
begin
  if AStart < FStart then
  begin
    FStart := AStart;
    if FStart < 0 then
      FStart := 0
    else if FStart >= OVERLAYSIZE then
      FStart := OVERLAYSIZE - 1;
  end;
  if AEnd > FEnd then
  begin
    FEnd := AEnd;
    if FEnd < 0 then
      FEnd := 0
    else if FEnd >= OVERLAYSIZE then
      FEnd := OVERLAYSIZE - 1;
  end;
end;

function TOverlayDrawer.BufferPosition(const AX, AY: Integer): Integer;
begin
  Result := AX + AY * OVERLAYWIDTH;
end;

function TOverlayDrawer.PatchLump(const APatchName: string): Integer;
var
  LName: string;
begin
  LName := APatchName;
  if Length(LName) > 8 then
  begin
    SetLength(LName, 8);
    FCanvas.Warning(Format('TOverlayDrawer.AddPatch(): Patch name "%s" has more than 8 characters, truncated to "%s"'#13#10,
      [APatchName, LName]));
  end;
  Result := FCanvas.FindPatchLump(LName);
  if Result < 0 then
    FCanvas.Warning(Format('TOverlayDrawer.AddPatch(): Invalid patch "%s"'#13#10, [LName]));
end;

procedure TOverlayDrawer.AddPatch(const ATicks: Integer; const APatchName: string;
  const AX, AY: Integer);
var
  LLump: Integer;
  LDrawer: POverlayDrawerRecord;
begin
  if ATicks < 0 then
    Exit;

  LLump := PatchLump(APatchName);
  if LLump < 0 then
    Exit;

  LDrawer := NewDrawer(OVR_DRAWPATCH, ATicks);
  LDrawer.X := AX;
  LDrawer.Y := AY;
  LDrawer.Parameter1 := LLump;
  LDrawer.TextParameter := ShortString(APatchName);
end;

procedure TOverlayDrawer.AddPatchStretched(const ATicks: Integer; const APatchName: string;
  const AX1, AY1, AX2, AY2: Integer);
var
  LLump: Integer;
  LDrawer: POverlayDrawerRecord;
begin
  if ATicks < 0 then
    Exit;

  LLump := PatchLump(APatchName);
  if LLump < 0 then
    Exit;

  LDrawer := NewDrawer(OVR_DRAWPATCHSTRETCHED, ATicks);
  LDrawer.X := AX1;
  LDrawer.Y := AY1;
  LDrawer.X2 := AX2;
  LDrawer.Y2 := AY2;
  LDrawer.Parameter1 := LLump;
  LDrawer.TextParameter := ShortString(APatchName);
end;

procedure TOverlayDrawer.AddPixel(const ATicks: Integer; const ARed, AGreen, ABlue: Byte;
  const AX, AY: Integer);
var
  LDrawer: POverlayDrawerRecord;
begin
  if ATicks < 0 then
    Exit;

  LDrawer := NewDrawer(OVR_DRAWPIXEL, ATicks);
  LDrawer.X := AX;
  LDrawer.Y := AY;
  LDrawer.Parameter1 := ARed;
  LDrawer.Parameter2 := AGreen;
  LDrawer.Parameter3 := ABlue;
end;

procedure TOverlayDrawer.AddRect(const ATicks: Integer; const ARed, AGreen, ABlue: Byte;
  const AX1, AY1, AX2, AY2: Integer);
var
  LDrawer: POverlayDrawerRecord;
begin
  if ATicks < 0 then
    Exit;

  LDrawer := NewDrawer(OVR_DRAWRECT, ATicks);
  LDrawer.X := AX1;
  LDrawer.Y := AY1;
  LDrawer.X2 := AX2;
  LDrawer.Y2 := AY2;
  LDrawer.Parameter1 := ARed;
  LDrawer.Parameter2 := AGreen;
  LDrawer.Parameter3 := ABlue;
end;

procedure TOverlayDrawer.AddLine(const ATicks: Integer; const ARed, AGreen, ABlue: Byte;
  const AX1, AY1, AX2, AY2: Integer);
var
  LDrawer: POverlayDrawerRecord;
begin
  if ATicks < 0 then
    Exit;

  LDrawer := NewDrawer(OVR_DRAWLINE, ATicks);
  LDrawer.X := AX1;
  LDrawer.Y := AY1;
  LDrawer.X2 := AX2;
  LDrawer.Y2 := AY2;
  LDrawer.Parameter1 := ARed;
  LDrawer.Parameter2 := AGreen;
  LDrawer.Parameter3 := ABlue;
end;

procedure TOverlayDrawer.AddText(const ATicks: Integer; const AText: string;
  const AAlign: Integer; const AX, AY: Integer);
var
  LDrawer: POverlayDrawerRecord;
begin
  if ATicks < 0 then
    Exit;

  LDrawer := NewDrawer(OVR_DRAWTEXT, ATicks);
  LDrawer.X := AX;
  LDrawer.Y := AY;
  LDrawer.TextParameter := ShortString(OverlayUpperCase(AText));
  LDrawer.Parameter1 := AAlign;
end;

procedure TOverlayDrawer.AddLeftText(const ATicks: Integer; const AText: string;
  const AX, AY: Integer);
begin
  AddText(ATicks, AText, OVR_ALIGN_LEFT, AX, AY);
end;

procedure TOverlayDrawer.AddRightText(const ATicks: Integer; const AText: string;
  const AX, AY: Integer);
begin
  AddText(ATicks, AText, OVR_ALIGN_RIGHT, AX, AY);
end;

procedure TOverlayDrawer.AddCenterText(const ATicks: Integer; const AText: string;
  const AX, AY: Integer);
begin
  AddText(ATicks, AText, OVR_ALIGN_CENTER, AX, AY);
end;

procedure TOverlayDrawer.DrawDrawers;
var
  LI, LJ: Integer;
  LDead, LDrawn: Integer;
  LLevelTime: Integer;
begin
  ClearScreen;
  LLevelTime := FCanvas.LevelTime;
  LDead := 0;
  LDrawn := 0;
  for LI := 0 to FNumDrawers - 1 do
    if LLevelTime <= FDrawers[LI].Tick then
    begin
      DrawDrawer(LI);
      Inc(LDrawn);
    end
    else
    begin
      Inc(LDead);
      FDrawers[LI].Kind := 0;
    end;

  if LDead > 0 then
  begin
    LJ := 0;
    for LI := 0 to FNumDrawers - 1 do
    begin
      if LJ < LI then
      begin
        if FDrawers[LI].Kind <> 0 then
        begin
          FDrawers[LJ] := FDrawers[LI];
          Inc(LJ);
        end;
      end
      else if FDrawers[LI].Kind <> 0 then
        Inc(LJ);
    end;
    FNumDrawers := LJ;
  end;
  FModified := FLastDrawCount <> LDrawn;
  FLastDrawCount := LDrawn;
  if FModified then
    FCanvas.MarkScreenDirty;
end;

function TOverlayDrawer.GetOverlayHeight: Integer;
var
  LLast: Integer;
  LWidth: Integer;
begin
  if FEnd < 0 then
    Exit(0);
  LLast := FLastOverlayLookup[FEnd];
  LWidth := FCanvas.ScreenWidth;
  Result := (LLast + LWidth) div LWidth;
  if Result > FCanvas.ScreenHeight then
    Result := FCanvas.ScreenHeight;
end;

procedure TOverlayDrawer.FlashToScreen;
var
  LData: TOverlayFlashData;
begin
  if FNumDrawers = 0 then
    Exit;

  if FCanvas.IsFirstInterpolation then
    DrawDrawers;

  if FEnd - FStart < 0 then
    Exit;

  LData.Lookup := FOverlayLookup;
  LData.FirstLookup := @FFirstOverlayLookup;
  LData.LastLookup := @FLastOverlayLookup;
  LData.Start := FStart;
  LData.Finish := FEnd;
  FCanvas.Flash(LData);
end;

end.
