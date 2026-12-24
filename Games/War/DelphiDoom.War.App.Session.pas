{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - a game that can be saved and loaded               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.App.Session;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.GameHost.Types, DelphiDoom.War.Ui.Intf,
  DelphiDoom.War.Save.Types, DelphiDoom.War.App.SessionTypes, DelphiDoom.War.App.SessionRequests;

type
  /// <summary>
  ///   A game and the history that made it. The model of the game is deterministic (the same generator, the same
  ///   times, the same input give the same game), so the history is what is saved: how the game started and, for each
  ///   frame, the time and the events of the player. A saved game also holds, when the game can give it, the snapshot
  ///   of its state at the last frame (issue #253): loading puts it back into a new game without playing anything, and
  ///   plays the history again only if there is no snapshot or this game refuses it (the history stays the way to check
  ///   a snapshot, VerifyLoad, and to load what has none). F5 and F9 save and load the quick slot
  /// </summary>
  TWarSession = class
  strict private
    FBuilder: TWarGameBuilder;
    FStart: TWarSessionStart;
    FDataSize: Cardinal;
    FRequests: TWarSessionRequests;
    FRequestsRef: IWarSessionRequests;
    FGame: IWarSessionGame;
    FFrames: TList<TWarSaveFrame>;
    FPending: TList<TGameHostEvent>;
    FBeforeReplay: TProc;
    FAfterReplay: TProc;
    FUseSnapshots: Boolean;
    FVerifyLoad: Boolean;
    FLastLoad: TWarLoadKind;
    FLastCheck: TWarLoadCheck;
    FLastSnapshotError: string;
    FLastSaveHadSnapshot: Boolean;
    function IsHotKey(const AEvent: TGameHostEvent): Boolean;
    function ReplayGame(const AStart: TWarSessionStart; const AContent: TWarSaveContent): IWarSessionGame;
    function RestoreGame(const AStart: TWarSessionStart; const ASnapshot: TBytes): IWarSessionGame;
    class function SameBytes(const ALeft, ARight: TBytes): Boolean; static;
  public
    /// <summary>
    ///   The builder makes the game (now, and each time a game is loaded); ADataSize is the size of the DATA.WAR in
    ///   use (a saved game of another file is refused). The two procedures, which may be nil, are called around the
    ///   replay of a loaded game and around the putting back of a snapshot: the program mutes the sound meanwhile
    /// </summary>
    constructor Create(const ABuilder: TWarGameBuilder; const AStart: TWarSessionStart; ADataSize: Cardinal;
      const ABeforeReplay, AAfterReplay: TProc);
    destructor Destroy; override;
    /// <summary>
    ///   An event of the window: the game sees it at once, and it goes in the history of the frame that comes next.
    ///   F5 and F9 are not the game's: they ask to save and to load
    /// </summary>
    procedure Post(const AEvent: TGameHostEvent);
    /// <summary>One frame of ADelta seconds, with the events posted since the last one</summary>
    procedure RunFrame(ADelta: Single);
    /// <summary>
    ///   The bytes of a saved game of the history so far, with the snapshot of the game when it gives one and no event
    ///   waits for the next frame (an event already seen by the game and not in the history would make the snapshot a
    ///   game that the history does not give)
    /// </summary>
    function Save: TBytes;
    /// <summary>
    ///   Makes a new game: from the snapshot of the bytes if they have one and the game takes it, else playing the
    ///   history again. The game that was running is let go when the new one is ready, and stays if it is not.
    ///   EWarSaveException if the bytes are not a game that this program can play
    /// </summary>
    procedure Load(const ABytes: TBytes);
    /// <summary>The game that is being played: the one made at the start, or the last one loaded</summary>
    property Game: IWarSessionGame read FGame;
    /// <summary>The requests of the menus and of the keys: the loop of the program takes them between two frames</summary>
    property RequestsObject: TWarSessionRequests read FRequests;
    /// <summary>The same requests as the games see them</summary>
    property Requests: IWarSessionRequests read FRequestsRef;
    /// <summary>The frames played, in this game or in the one that was loaded</summary>
    function FrameCount: Integer;
    /// <summary>How the game that is being played started</summary>
    property Start: TWarSessionStart read FStart;
    /// <summary>False: Load ignores the snapshots and always plays the history again (to measure it, to compare). True by default</summary>
    property UseSnapshots: Boolean read FUseSnapshots write FUseSnapshots;
    /// <summary>
    ///   True: a load from a snapshot also plays the history again and compares the two states byte by byte
    ///   (LastCheck); if they differ the game played again is the one that goes on. False by default
    /// </summary>
    property VerifyLoad: Boolean read FVerifyLoad write FVerifyLoad;
    /// <summary>How the last load made the game</summary>
    property LastLoad: TWarLoadKind read FLastLoad;
    /// <summary>What the check of the last load said</summary>
    property LastCheck: TWarLoadCheck read FLastCheck;
    /// <summary>Why the snapshot of the last load was refused; empty if it was not</summary>
    property LastSnapshotError: string read FLastSnapshotError;
    /// <summary>The last Save wrote a snapshot</summary>
    property LastSaveHadSnapshot: Boolean read FLastSaveHadSnapshot;
  end;

implementation

uses
  DelphiDoom.War.Save.Writer, DelphiDoom.War.Save.Reader;

const
  VK_F5_KEY = $74;
  VK_F9_KEY = $78;

{ TWarSession }

constructor TWarSession.Create(const ABuilder: TWarGameBuilder; const AStart: TWarSessionStart; ADataSize: Cardinal;
  const ABeforeReplay, AAfterReplay: TProc);
begin
  inherited Create;
  if not Assigned(ABuilder) then
    raise EArgumentNilException.Create('ABuilder');
  FBuilder := ABuilder;
  FStart := AStart;
  FDataSize := ADataSize;
  FBeforeReplay := ABeforeReplay;
  FAfterReplay := AAfterReplay;
  FUseSnapshots := True;
  FRequests := TWarSessionRequests.Create;
  FRequestsRef := FRequests;
  FFrames := TList<TWarSaveFrame>.Create;
  FPending := TList<TGameHostEvent>.Create;
  FGame := FBuilder(FStart, FRequestsRef);
end;

destructor TWarSession.Destroy;
begin
  FGame := nil;
  FPending.Free;
  FFrames.Free;
  FRequestsRef := nil;
  inherited Destroy;
end;

function TWarSession.IsHotKey(const AEvent: TGameHostEvent): Boolean;
begin
  Result := (AEvent.Kind in [hekKeyDown, hekKeyUp]) and ((AEvent.VirtualKey = VK_F5_KEY) or
    (AEvent.VirtualKey = VK_F9_KEY));
end;

procedure TWarSession.Post(const AEvent: TGameHostEvent);
begin
  if IsHotKey(AEvent) then
  begin
    if AEvent.Kind = hekKeyDown then
    begin
      if AEvent.VirtualKey = VK_F5_KEY then
        FRequests.RequestSave
      else
        FRequests.RequestLoad;
    end;
    Exit;
  end;
  if TWarSaveWriter.IsSaved(AEvent) then
    FPending.Add(AEvent);
  FGame.Post(AEvent);
end;

procedure TWarSession.RunFrame(ADelta: Single);
var
  LFrame: TWarSaveFrame;
begin
  LFrame.Delta := ADelta;
  LFrame.Events := FPending.ToArray;
  FPending.Clear;
  FFrames.Add(LFrame);
  FGame.RunFrame(ADelta);
end;

function TWarSession.FrameCount: Integer;
begin
  Result := FFrames.Count;
end;

function TWarSession.Save: TBytes;
var
  LContent: TWarSaveContent;
begin
  LContent := Default(TWarSaveContent);
  LContent.Seed := FStart.Seed;
  LContent.DataSize := FDataSize;
  LContent.StartRace := FStart.Race;
  LContent.StartMission := FStart.Mission;
  LContent.Introduction := FStart.Introduction;
  LContent.Endings := FStart.Endings;
  LContent.Frames := FFrames.ToArray;
  if FPending.Count = 0 then
    LContent.Snapshot := FGame.CaptureState;
  FLastSaveHadSnapshot := Length(LContent.Snapshot) > 0;
  Result := TWarSaveWriter.Write(LContent);
end;

class function TWarSession.SameBytes(const ALeft, ARight: TBytes): Boolean;
begin
  Result := (Length(ALeft) = Length(ARight)) and ((Length(ALeft) = 0) or CompareMem(@ALeft[0], @ARight[0],
    Length(ALeft)));
end;

function TWarSession.ReplayGame(const AStart: TWarSessionStart; const AContent: TWarSaveContent): IWarSessionGame;
var
  LFrame: Integer;
  LEvent: Integer;
begin
  Result := FBuilder(AStart, FRequestsRef);
  if Assigned(FBeforeReplay) then
    FBeforeReplay();
  try
    for LFrame := 0 to High(AContent.Frames) do
    begin
      // only the last frame is painted: every picture starts from a cleared canvas, so the others would be thrown away
      Result.SetDrawing(LFrame = High(AContent.Frames));
      for LEvent := 0 to High(AContent.Frames[LFrame].Events) do
        Result.Post(AContent.Frames[LFrame].Events[LEvent]);
      Result.RunFrame(AContent.Frames[LFrame].Delta);
    end;
  finally
    if Assigned(FAfterReplay) then
      FAfterReplay();
  end;
end;

function TWarSession.RestoreGame(const AStart: TWarSessionStart; const ASnapshot: TBytes): IWarSessionGame;
begin
  Result := FBuilder(AStart, FRequestsRef);
  if Assigned(FBeforeReplay) then
    FBeforeReplay();
  try
    try
      Result.RestoreState(ASnapshot);
    except
      // whatever the reason, a snapshot that this game does not take back is not loaded: the history is (the caller
      // plays it again), so the reason is kept and the game made for the snapshot is let go
      on E: Exception do
      begin
        FLastSnapshotError := E.Message;
        Result := nil;
      end;
    end;
  finally
    if Assigned(FAfterReplay) then
      FAfterReplay();
  end;
end;

procedure TWarSession.Load(const ABytes: TBytes);
var
  LContent: TWarSaveContent;
  LStart: TWarSessionStart;
  LGame: IWarSessionGame;
  LReplayed: IWarSessionGame;
  LKind: TWarLoadKind;
  LCheck: TWarLoadCheck;
begin
  LContent := TWarSaveReader.Read(ABytes, FDataSize);
  LStart.Seed := LContent.Seed;
  LStart.Race := LContent.StartRace;
  LStart.Mission := LContent.StartMission;
  LStart.Introduction := LContent.Introduction;
  LStart.Endings := LContent.Endings;
  FLastSnapshotError := '';
  LGame := nil;
  LKind := wlkReplay;
  LCheck := wlcNotDone;
  if FUseSnapshots and (Length(LContent.Snapshot) > 0) then
    LGame := RestoreGame(LStart, LContent.Snapshot);
  if Assigned(LGame) then
  begin
    LKind := wlkSnapshot;
    if FVerifyLoad then
    begin
      LReplayed := ReplayGame(LStart, LContent);
      if SameBytes(LGame.CaptureState, LReplayed.CaptureState) then
        LCheck := wlcSame
      else
      begin
        LCheck := wlcDifferent;
        LGame := LReplayed;
        LKind := wlkReplay;
      end;
    end;
  end
  else
    LGame := ReplayGame(LStart, LContent);
  // what the buttons asked while the old frames were played again was asked then, not now
  FRequests.Clear;
  FStart := LStart;
  FFrames.Clear;
  FFrames.AddRange(LContent.Frames);
  FPending.Clear;
  FGame := LGame;
  FLastLoad := LKind;
  FLastCheck := LCheck;
end;

end.
