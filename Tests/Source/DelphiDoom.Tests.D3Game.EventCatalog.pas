{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the events of the game       }
{                                                                              }
{  A script machine on fakes. The declarations of the scripts are written here }
{  from the catalog: no script of the game is in the repository.               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.EventCatalog;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.D3Game.EventCatalog;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3EventCatalog = class
  strict private
    class function ScriptTypeName(const AType: AnsiChar): AnsiString; static;
  public
    /// <summary>
    ///   A <c>scriptEvent</c> line for every event of the catalog that a script can declare: not the internal ones
    ///   (<c>&lt;name&gt;</c>) and not the ones with a trace argument
    /// </summary>
    class function ScriptEventDeclarations: AnsiString; static;
    [Test]
    procedure DovrebbeDefinireOgniEventoUnaVolta;
    [Test]
    [TestCase('con un argomento', 'activateTargets,e,-')]
    [TestCase('con ritorno', 'getName,-,s')]
    [TestCase('di una classe non portata', 'playAnim,ds,d')]
    procedure DovrebbeAvereFormatoETipoDellOriginale(const AName, AFormat, AReturnType: string);
    [Test]
    procedure DovrebbeFarCompilareLaDichiarazioneDiOgniEvento;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventRegistry, DelphiDoom.Tests.DoomScript.Rig;

class function TTestD3EventCatalog.ScriptTypeName(const AType: AnsiChar): AnsiString;
begin
  case AType of
    DS_EVENT_INTEGER, DS_EVENT_FLOAT:
      Result := 'float';
    DS_EVENT_VECTOR:
      Result := 'vector';
    DS_EVENT_STRING:
      Result := 'string';
    DS_EVENT_ENTITY, DS_EVENT_ENTITY_NULL:
      Result := 'entity';
  else
    Result := 'void';
  end;
end;

class function TTestD3EventCatalog.ScriptEventDeclarations: AnsiString;
var
  LIndex: Integer;
  LParm: Integer;
  LDefinition: TD3EventDefinition;
  LParms: AnsiString;
begin
  Result := '';
  for LIndex := 0 to TD3EventCatalog.Count - 1 do
  begin
    LDefinition := TD3EventCatalog.Definition(LIndex);
    if (LDefinition.Name[1] = '<') or (Pos(AnsiString(DS_EVENT_TRACE), LDefinition.Format) > 0) then
      Continue;
    LParms := '';
    for LParm := 1 to Length(LDefinition.Format) do
    begin
      if LParm > 1 then
        LParms := LParms + ', ';
      LParms := LParms + ScriptTypeName(LDefinition.Format[LParm]) + ' p' + AnsiString(IntToStr(LParm));
    end;
    Result := Result + 'scriptEvent ' + ScriptTypeName(LDefinition.ReturnType) + ' ' + LDefinition.Name + '(' +
      LParms + ');'#10;
  end;
end;

procedure TTestD3EventCatalog.DovrebbeDefinireOgniEventoUnaVolta;
var
  LEvents: TDoomScriptEventRegistry;
begin
  LEvents := TDoomScriptEventRegistry.Create;
  try
    TD3EventCatalog.Define(LEvents);
    Assert.AreEqual(473, TD3EventCatalog.Count);
    Assert.AreEqual(473, LEvents.Count, 'nessun nome ripetuto');
    TD3EventCatalog.Define(LEvents);
    Assert.AreEqual(473, LEvents.Count, 'le definizioni uguali sono condivise');
  finally
    LEvents.Free;
  end;
end;

procedure TTestD3EventCatalog.DovrebbeAvereFormatoETipoDellOriginale(const AName, AFormat, AReturnType: string);
var
  LEvents: TDoomScriptEventRegistry;
  LExpected: AnsiChar;
  LFormat: string;
begin
  LExpected := DS_EVENT_VOID;
  // '-' stands for none in the test cases
  if AReturnType <> '-' then
    LExpected := AnsiChar(AReturnType[1]);
  LFormat := AFormat;
  if LFormat = '-' then
    LFormat := '';
  LEvents := TDoomScriptEventRegistry.Create;
  try
    TD3EventCatalog.Define(LEvents);
    Assert.IsNotNull(LEvents.FindEvent(AnsiString(AName)));
    Assert.AreEqual(LFormat, string(LEvents.FindEvent(AnsiString(AName)).ArgFormat));
    Assert.AreEqual(Ord(LExpected), Ord(LEvents.FindEvent(AnsiString(AName)).ReturnType));
  finally
    LEvents.Free;
  end;
end;

procedure TTestD3EventCatalog.DovrebbeFarCompilareLaDichiarazioneDiOgniEvento;
var
  LRig: TDoomScriptTestRig;
begin
  LRig := TDoomScriptTestRig.Create;
  try
    TD3EventCatalog.Define(LRig.Machine.Events);
    Assert.AreEqual('', LRig.CompileError(ScriptEventDeclarations));
  finally
    LRig.Free;
  end;
end;

end.
