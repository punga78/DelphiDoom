{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the 3D models library - the OLD MODELDEF parser        }
{                                                                              }
{  The text of SC_DoParseModelDefinition of gl_models.pas as it was before     }
{  issue #177 (slice 3), with shims at the places where it touched the engine  }
{  (the token list, the warnings, gld_AddModel, gld_AddModelState and          }
{  gld_AddModelTexture): it is the reference of the parity tests.              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Models.OldModelDefinition;

interface

uses
  DelphiDoom.Logging.Intf,
  DelphiDoom.Models.Definition.Intf,
  DelphiDoom.Models.ModelDefinitionSink.Intf;

/// <summary>The old parser; the results go to the sink and the problems to the log</summary>
procedure OldParseModelDefinition(const AIn_text: string; const ASink: IModelDefinitionSink;
  const ALookup: IModelDefinitionLookup; const ALog: ILog);

implementation

uses
  System.SysUtils,
  System.Classes,
  DelphiDoom.Scanner.Scanner,
  DelphiDoom.Models.Definition.Types;

type
  // shim of TTokenList (sc_tokens.pas): the same IndexOfToken on a TStringList
  TTokenList = class(TStringList)
  public
    function IndexOfToken(const AText: string): Integer;
  end;

  TDStringList = TStringList;

  modelstate_t = record
    modelidx: integer;
    texture: integer;
    startframe,
    endframe: integer;
    nextframe: integer;
    state: integer;
    transparency: single;
  end;

  modelmanageritem_t = record
    name: string;
    proc: string;
    xoffset: single;
    yoffset: single;
    zoffset: single;
    xscale: single;
    yscale: single;
    zscale: single;
    framemerge: TDStringList;
  end;

var
  OldSink: IModelDefinitionSink;
  OldLookup: IModelDefinitionLookup;
  OldLog: ILog;

function TTokenList.IndexOfToken(const AText: string): Integer;
var
  LI, LJ: integer;
  LList: TStringList;
  LStmp: string;
begin
  result := IndexOf(AText);
  if result > -1 then
    exit;

  LList := TStringList.Create;
  try
    for LI := 0 to Count - 1 do
    begin
      LStmp := Strings[LI];
      if Pos(',', LStmp) > 0 then
      begin
        LList.Clear;
        LList.Delimiter := ',';
        LList.StrictDelimiter := True;
        LList.DelimitedText := LStmp;
        for LJ := 0 to LList.Count - 1 do
          LList[LJ] := Trim(LList[LJ]);
        if LList.IndexOf(AText) > -1 then
        begin
          result := LI;
          exit;
        end;
      end;
    end;
  finally
    LList.Free;
  end;
end;

procedure I_Warning(const AFmt: string; const AArgs: array of const);
begin
  OldLog.Warning(Format(AFmt, AArgs));
end;

function strupper(const AText: string): string;
begin
  result := UpperCase(AText);
end;

function gld_AddModel(const AItem: modelmanageritem_t): integer;
var
  LItem: TModelDefinitionItem;
  LI: integer;
begin
  LItem.Name := AItem.name;
  LItem.Proc := AItem.proc;
  LItem.XOffset := AItem.xoffset;
  LItem.YOffset := AItem.yoffset;
  LItem.ZOffset := AItem.zoffset;
  LItem.XScale := AItem.xscale;
  LItem.YScale := AItem.yscale;
  LItem.ZScale := AItem.zscale;
  SetLength(LItem.FrameMerge, AItem.framemerge.Count);
  for LI := 0 to AItem.framemerge.Count - 1 do
    LItem.FrameMerge[LI] := AItem.framemerge[LI];
  Result := OldSink.AddModel(LItem);
end;

procedure gld_AddModelState(const AItem: modelstate_t);
var
  LState: TModelDefinitionState;
begin
  LState.ModelIndex := AItem.modelidx;
  LState.Texture := AItem.texture;
  LState.StartFrame := AItem.startframe;
  LState.EndFrame := AItem.endframe;
  LState.NextFrame := AItem.nextframe;
  LState.State := AItem.state;
  LState.Transparency := AItem.transparency;
  OldSink.AddState(LState);
end;

function gld_AddModelTexture(const ATexturename: string): integer;
begin
  Result := OldSink.AddTexture(ATexturename);
end;

// ------------------------- the old text starts here ---------------------------

procedure OldParseModelDefinition(const AIn_text: string; const ASink: IModelDefinitionSink;
  const ALookup: IModelDefinitionLookup; const ALog: ILog);
var
  LSc: TScriptScanner;
  LTokens: TTokenList;
  LToken: string;
  LToken_idx: integer;
  LModelstate: modelstate_t;
  LModelitem: modelmanageritem_t;
  LModelpending: boolean;
  LStatepending: boolean;
begin
  OldSink := ASink;
  OldLookup := ALookup;
  OldLog := ALog;
  LTokens := TTokenList.Create;
  LModelitem.framemerge := TDStringList.Create;
  LTokens.Add('MODELDEF, MODELDEFINITION');
  LTokens.Add('STATE');
  LTokens.Add('OFFSET, ZOFFSET, OFFSETZ');
  LTokens.Add('SCALE');
  LTokens.Add('TEXTURE');
  LTokens.Add('FRAME, FRAME1, STARTFRAME');
  LTokens.Add('FRAME2, ENDFRAME, NEXTFRAME'); // JVAL: used from version 2.0.3.706 and up
  LTokens.Add('MODEL');
  LTokens.Add('FRAMEMERGE');
  LTokens.Add('TRANSPARENCY');
  LTokens.Add('XOFFSET, OFFSETX'); // 10
  LTokens.Add('YOFFSET, OFFSETY'); // 11
  LTokens.Add('XSCALE, SCALEX');   // 12
  LTokens.Add('YSCALE, SCALEY');   // 13
  LTokens.Add('ZSCALE, SCALEZ');   // 14
  LTokens.Add('PROC');             // 15

  LSc := TScriptScanner.Create(AIn_text, ALog);

  LModelpending := false;
  LStatepending := false;
  // the old code left these fields with the content of the stack
  LModelitem.name := '';
  LModelitem.proc := '';
  LModelitem.xoffset := 0.0;
  LModelitem.yoffset := 0.0;
  LModelitem.zoffset := 0.0;
  LModelitem.xscale := 1.0;
  LModelitem.yscale := 1.0;
  LModelitem.zscale := 1.0;
  FillChar(LModelstate, SizeOf(LModelstate), 0);

  while LSc.GetString do
  begin
    LToken := strupper(LSc.AsString);
    LToken_idx := LTokens.IndexOfToken(LToken);
    case LToken_idx of
      0: // MODEL DEFINITION
        begin
          LModelpending := true;
          LModelitem.name := '';
          LModelitem.proc := '';
          LModelitem.xoffset := 0.0;
          LModelitem.yoffset := 0.0;
          LModelitem.zoffset := 0.0;
          LModelitem.xscale := 1.0;
          LModelitem.yscale := 1.0;
          LModelitem.zscale := 1.0;
          LModelitem.framemerge.Clear;
          if not LSc.GetString then
          begin
            I_Warning('SC_ParseModelDefinition(): Token expected at line %d'#13#10, [LSc.Line]);
            break;
          end;
          LModelitem.name := strupper(LSc.AsString);

          while LSc.GetString do
          begin
            LToken := strupper(LSc.AsString);
            LToken_idx := LTokens.IndexOfToken(LToken);
            case LToken_idx of
              2:  // Offset / zoffset
                begin
                  LSc.MustGetFloat;
                  LModelitem.zoffset := LSc.AsFloat;
                end;
             10:  // xoffset
                begin
                  LSc.MustGetFloat;
                  LModelitem.xoffset := LSc.AsFloat;
                end;
             11:  // yoffset
                begin
                  LSc.MustGetFloat;
                  LModelitem.xoffset := LSc.AsFloat;
                end;
              3:  // Scale
                begin
                  LSc.MustGetFloat;
                  LModelitem.xscale := LSc.AsFloat;
                  LModelitem.yscale := LSc.AsFloat;
                  LModelitem.zscale := LSc.AsFloat;
                end;
             12:  // xscale
                begin
                  LSc.MustGetFloat;
                  LModelitem.xscale := LSc.AsFloat;
                end;
             13:  // yscale
                begin
                  LSc.MustGetFloat;
                  LModelitem.yscale := LSc.AsFloat;
                end;
             14:  // zscale
                begin
                  LSc.MustGetFloat;
                  LModelitem.zscale := LSc.AsFloat;
                end;
              8:  // FRAMEMERGE
                begin
                  LSc.MustGetString;
                  LModelitem.framemerge.Add(strupper(LSc.AsString));
                end;
             15:  // PROC
                begin
                  LSc.MustGetString;
                  LModelitem.proc := LSc.AsString;
                end;
            else
              begin
                gld_AddModel(LModelitem);
                LModelpending := false;
                LSc.UnGet;
                break;
              end;
            end;
          end;
        end;

      1: // STATE DEFINITION
        begin
          LStatepending := true;
          FillChar(LModelstate, SizeOf(modelstate_t), 0);
          LModelitem.xoffset := 0.0;
          LModelitem.yoffset := 0.0;
          LModelitem.zoffset := 0.0;
          LModelitem.xscale := 1.0;
          LModelitem.yscale := 1.0;
          LModelitem.zscale := 1.0;
          LModelitem.framemerge.Clear;

          LModelstate.modelidx := -1;
          LModelstate.texture := -1;
          LModelstate.startframe := -1;
          LModelstate.endframe := -1;
          LModelstate.nextframe := -1; // JVAL: runtime only!
          LModelstate.transparency := 1.0;
          if not LSc.GetString then
          begin
            I_Warning('SC_ParseModelDefinition(): Token expected at line %d'#13#10, [LSc.Line]);
            break;
          end;
          LModelstate.state := OldLookup.FindState(strupper(LSc.AsString));
          if LModelstate.state < 0 then
          begin
            I_Warning('SC_ParseModelDefinition(): Unknown state "%s" at line %d'#13#10, [LSc.AsString, LSc.Line]);
            LModelstate.state := 0; // S_NULL
          end;

          while LSc.GetString do
          begin
            LToken := strupper(LSc.AsString);
            LToken_idx := LTokens.IndexOfToken(LToken);
            case LToken_idx of
              7:  // Model
                begin
                  LSc.MustGetString;
                  LModelitem.name := strupper(LSc.AsString);
                  LModelitem.proc := '';
                  LModelitem.xoffset := 0.0;
                  LModelitem.yoffset := 0.0;
                  LModelitem.zoffset := 0.0;
                  LModelitem.xscale := 1.0;
                  LModelitem.yscale := 1.0;
                  LModelitem.zscale := 1.0;
                  LModelstate.modelidx := gld_AddModel(LModelitem);
                end;
              4:  // Texture
                begin
                  LSc.MustGetString;
                  LModelstate.texture := gld_AddModelTexture(strupper(LSc.AsString));
                end;
              5:  // startframe
                begin
                  LSc.MustGetInteger;
                  LModelstate.startframe := LSc.AsInteger;
                  if LModelstate.endframe < 0 then
                    LModelstate.endframe := LModelstate.startframe;
                end;
              6:  // endframe
                begin
                  LSc.MustGetInteger;
                  LModelstate.endframe := LSc.AsInteger;
                end;
              9:  // transparency
                begin
                  LSc.MustGetFloat;
                  LModelstate.transparency := LSc.AsFloat;
                end;
            else
              begin
                gld_AddModelState(LModelstate);
                LStatepending := false;
                LSc.UnGet;
                break;
              end;
            end;
          end;
        end;

      else
        begin
          I_Warning('SC_ParseModelDefinition(): Unknown token "%s" at line %d'#13#10, [LToken, LSc.Line]);
        end;
    end;
  end;

  if LModelpending then
    gld_AddModel(LModelitem);
  if LStatepending then
    gld_AddModelState(LModelstate);

  LSc.Free;
  LTokens.Free;
  LModelitem.framemerge.Free;
end;

end.
