{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - light check of an ACTORDEF or DECORATE lump        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.ActorDefChecker;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Mcp.DefinitionChecker.Intf;

type
  /// <summary>
  ///   IMcpDefinitionChecker of ACTORDEF and DECORATE. The parser of the engine (IdTech1\ActorDef)
  ///   needs the tables of the game (flags, things, states, scripts) that only the engine has, so
  ///   this is a check of the shape only: braces that close, strings and comments that end, at least
  ///   one ACTOR. The engine says the rest when it loads the lump: game_run gives its warnings
  /// </summary>
  TMcpActorDefChecker = class(TInterfacedObject, IMcpDefinitionChecker)
  strict private
    FKind: string;
    FLumpName: string;
  public
    /// <summary>AKind is actordef or decorate, ALumpName the lump (ACTORDEF, DECORATE)</summary>
    constructor Create(const AKind, ALumpName: string);
    /// <summary>actordef or decorate</summary>
    function GetKind: string;
    /// <summary>ACTORDEF or DECORATE</summary>
    function GetLumpName: string;
    /// <summary>doom, heretic, hexen, strife</summary>
    function GetGames: TArray<string>;
    /// <summary>The problems of the shape of the text</summary>
    function Check(const AText, AGame: string; const ALumps: TArray<string>): TArray<string>;
  end;

implementation

const
  ACTOR_WORD = 'ACTOR';

resourcestring
  SExtraBrace = 'line %d: a } without its {';
  SOpenBraces = 'the text ends with %d { not closed (the first at line %d)';
  SOpenString = 'line %d: a string that does not end on its line';
  SOpenComment = 'line %d: a /* comment that does not end';
  SNoActor = 'the text has no ACTOR';

{ TMcpActorDefChecker }

constructor TMcpActorDefChecker.Create(const AKind, ALumpName: string);
begin
  inherited Create;
  FKind := AKind;
  FLumpName := ALumpName;
end;

function TMcpActorDefChecker.GetKind: string;
begin
  Result := FKind;
end;

function TMcpActorDefChecker.GetLumpName: string;
begin
  Result := FLumpName;
end;

function TMcpActorDefChecker.GetGames: TArray<string>;
begin
  Result := ['doom', 'heretic', 'hexen', 'strife'];
end;

function TMcpActorDefChecker.Check(const AText, AGame: string; const ALumps: TArray<string>): TArray<string>;
var
  LIndex: Integer;
  LLine: Integer;
  LDepth: Integer;
  LFirstOpen: Integer;
  LCommentLine: Integer;
  LStringLine: Integer;
  LWord: string;
  LHasActor: Boolean;
  LCharacter: Char;
begin
  Result := nil;
  LLine := 1;
  LDepth := 0;
  LFirstOpen := 0;
  LCommentLine := 0;
  LStringLine := 0;
  LHasActor := False;
  LWord := '';
  LIndex := 1;
  while LIndex <= Length(AText) do
  begin
    LCharacter := AText[LIndex];
    if LCharacter = #10 then
    begin
      if LStringLine > 0 then
      begin
        Result := Result + [Format(SOpenString, [LStringLine])];
        LStringLine := 0;
      end;
      Inc(LLine);
    end;
    if LCommentLine > 0 then
    begin
      if (LCharacter = '*') and (LIndex < Length(AText)) and (AText[LIndex + 1] = '/') then
      begin
        LCommentLine := 0;
        Inc(LIndex);
      end;
    end
    else if LStringLine > 0 then
    begin
      if LCharacter = '"' then
        LStringLine := 0;
    end
    else if (LCharacter = '/') and (LIndex < Length(AText)) and (AText[LIndex + 1] = '/') then
    begin
      // a line comment: to the end of the line
      while (LIndex < Length(AText)) and (AText[LIndex + 1] <> #10) do
        Inc(LIndex);
    end
    else if (LCharacter = '/') and (LIndex < Length(AText)) and (AText[LIndex + 1] = '*') then
    begin
      LCommentLine := LLine;
      Inc(LIndex);
    end
    else if LCharacter = '"' then
      LStringLine := LLine
    else if LCharacter = '{' then
    begin
      if LDepth = 0 then
        LFirstOpen := LLine;
      Inc(LDepth);
    end
    else if LCharacter = '}' then
    begin
      if LDepth = 0 then
        Result := Result + [Format(SExtraBrace, [LLine])]
      else
        Dec(LDepth);
    end;
    // the words outside comments and strings, for ACTOR
    if (LCommentLine = 0) and (LStringLine = 0) and
      CharInSet(LCharacter, ['A'..'Z', 'a'..'z', '0'..'9', '_']) then
      LWord := LWord + LCharacter
    else
    begin
      if SameText(LWord, ACTOR_WORD) then
        LHasActor := True;
      LWord := '';
    end;
    Inc(LIndex);
  end;
  if SameText(LWord, ACTOR_WORD) then
    LHasActor := True;
  if LStringLine > 0 then
    Result := Result + [Format(SOpenString, [LStringLine])];
  if LCommentLine > 0 then
    Result := Result + [Format(SOpenComment, [LCommentLine])];
  if LDepth > 0 then
    Result := Result + [Format(SOpenBraces, [LDepth, LFirstOpen])];
  if not LHasActor then
    Result := Result + [SNoActor];
end;

end.
