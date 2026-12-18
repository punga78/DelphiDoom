{******************************************************************************}
{                                                                              }
{  DelphiDoom: map file library - the model of a .proc file                    }
{                                                                              }
{  Model of what idRenderWorldLocal::InitFromMap reads                         }
{  (RenderWorld_load.cpp), Doom 3 GPL Source Code. Based on the Doom 3 GPL     }
{  Source Code (id Software). Copyright (C) 1999-2011 id Software LLC, a       }
{  ZeniMax Media company. This unit is derived from the Doom 3 GPL source      }
{  code and is therefore available under the GNU General Public License,       }
{  version 3 or (at your option) any later version, with the additional terms  }
{  of the Doom 3 Source Code License (Reference\doom3\COPYING.txt:             }
{  preservation of legal notices and trademarks, no use of the licensors'      }
{  names for publicity, warranty disclaimer). The repository as a whole is     }
{  GPL v2 or later.                                                            }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.MapFile.Proc.ProcFile;

interface

uses
  System.Generics.Collections, DelphiDoom.MapFile.Proc.Types, DelphiDoom.MapFile.Proc.Model,
  DelphiDoom.MapFile.Proc.ShadowModel, DelphiDoom.MapFile.Proc.Portal;

type
  /// <summary>
  ///   The content of a .proc file: the models and the shadow models (the original keeps one
  ///   list; here the two kinds are apart and each keeps the order of the file), the number of
  ///   areas and the portals of the "interAreaPortals" section, and the "nodes" section. All
  ///   the objects belong to the file. A file without "interAreaPortals" is a world of a single
  ///   area for the renderer: <c>HasPortalSection</c> and <c>HasNodeSection</c> tell whether the
  ///   sections were there
  /// </summary>
  TProcFile = class
  strict private
    FName: AnsiString;
    FModels: TObjectList<TProcModel>;
    FShadowModels: TObjectList<TProcShadowModel>;
    FPortals: TObjectList<TProcPortal>;
    FNodes: TList<TProcNode>;
    FNumAreas: Integer;
    FHasPortalSection: Boolean;
    FHasNodeSection: Boolean;
  public
    /// <summary>Creates an empty file with no sections and no areas.</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>Name of the file without extension.</summary>
    property Name: AnsiString read FName write FName;
    /// <summary>The models in file order; the file owns them.</summary>
    property Models: TObjectList<TProcModel> read FModels;
    /// <summary>The shadow models in file order, apart from the models; the file owns them.</summary>
    property ShadowModels: TObjectList<TProcShadowModel> read FShadowModels;
    /// <summary>The inter-area portals in file order; the file owns them.</summary>
    property Portals: TObjectList<TProcPortal> read FPortals;
    /// <summary>The nodes of the area tree, indexed by node number (the root is 0); the file owns them.</summary>
    property Nodes: TList<TProcNode> read FNodes;
    /// <summary>numPortalAreas</summary>
    property NumAreas: Integer read FNumAreas write FNumAreas;
    /// <summary>True if the "interAreaPortals" section is present (read) or must be written.</summary>
    property HasPortalSection: Boolean read FHasPortalSection write FHasPortalSection;
    /// <summary>True if the "nodes" section is present (read) or must be written.</summary>
    property HasNodeSection: Boolean read FHasNodeSection write FHasNodeSection;
    /// <summary>The model with the name, compared without regard to case (the model manager does so); nil if none</summary>
    function FindModel(const AName: AnsiString): TProcModel;
    /// <summary>The shadow model with the given name, compared without regard to case; nil if none.</summary>
    function FindShadowModel(const AName: AnsiString): TProcShadowModel;
  end;

implementation

uses
  System.SysUtils;

{ TProcFile }

constructor TProcFile.Create;
begin
  inherited Create;
  FModels := TObjectList<TProcModel>.Create(True);
  FShadowModels := TObjectList<TProcShadowModel>.Create(True);
  FPortals := TObjectList<TProcPortal>.Create(True);
  FNodes := TList<TProcNode>.Create;
end;

destructor TProcFile.Destroy;
begin
  FNodes.Free;
  FPortals.Free;
  FShadowModels.Free;
  FModels.Free;
  inherited Destroy;
end;

function TProcFile.FindModel(const AName: AnsiString): TProcModel;
var
  LModel: TProcModel;
begin
  for LModel in FModels do
    if SameText(string(LModel.Name), string(AName)) then
      Exit(LModel);
  Result := nil;
end;

function TProcFile.FindShadowModel(const AName: AnsiString): TProcShadowModel;
var
  LModel: TProcShadowModel;
begin
  for LModel in FShadowModels do
    if SameText(string(LModel.Name), string(AName)) then
      Exit(LModel);
  Result := nil;
end;

end.
