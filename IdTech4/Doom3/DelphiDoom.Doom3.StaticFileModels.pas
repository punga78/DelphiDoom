{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the static models of the files        }
{                                                                              }
{  Written for this repository. It links the units of IdTech4\D3Render and     }
{  IdTech4\D3Game that are derived from the Doom 3 GPL Source Code, so it is   }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt), like them. The repository as a  }
{  whole is GPL v2 or later.                                                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.StaticFileModels;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.IdLib.Core.Intf, DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Intf,
  DelphiDoom.D3Render.ModelResolver.Intf;

type
  /// <summary>
  ///   renderModelManager->FindModel of an <c>.ase</c>, <c>.lwo</c> or <c>.ma</c> name for the render world of the
  ///   game: a model manager of <c>Framework\Formati\Models</c> with the standard loaders over the files of the game
  ///   (the pictures of the ASE and MA materials named as OSPathToRelativePath, the two sided and unsmoothed surfaces
  ///   answered by the material declarations), started, behind the resolver of <c>IdTech4\D3Render</c>
  /// </summary>
  TD3StaticFileModels = class sealed
  public
    /// <summary>
    ///   The resolver over the files and the declarations of the game; the log receives the warnings of the files
    ///   (may be nil)
    /// </summary>
    class function CreateModelResolver(const AFiles: IIdLibFileSystem; const AFinder: IDeclFinder;
      const ALog: IIdLibLog): ID3RenderModelResolver; static;
  end;

implementation

uses
  DelphiDoom.Models.Source.Intf, DelphiDoom.Models.Static.Types, DelphiDoom.Models.Static.Ase.Types,
  DelphiDoom.Models.Manager.Intf, DelphiDoom.Models.Manager.Factory, DelphiDoom.D3Game.ModelFileSource,
  DelphiDoom.D3Game.ModelPathResolver, DelphiDoom.D3Game.StaticMaterialInfo, DelphiDoom.D3Render.StaticFileFactory;

{ TD3StaticFileModels }

class function TD3StaticFileModels.CreateModelResolver(const AFiles: IIdLibFileSystem; const AFinder: IDeclFinder;
  const ALog: IIdLibLog): ID3RenderModelResolver;
var
  LSource: IModelFileSource;
  LResolver: TStaticPathResolver;
  LManager: IRenderModelManager;
  LLog: IIdLibLog;
begin
  LSource := TD3ModelFileSource.Create(AFiles);
  LLog := ALog;
  LResolver :=
    function(const APath: AnsiString): AnsiString
    begin
      Result := TD3ModelPaths.RelativePath(APath, LLog);
    end;
  LManager := TRenderModelManagerFactory.CreateManager(LSource,
    TRenderModelManagerFactory.CreateStandardLoaders(LSource, TStaticLoadOptions.Default, LResolver,
    TD3StaticMaterialInfo.Create(AFinder), ALog), ALog);
  LManager.Init;
  // the warnings of the silhouette edges are DWarning, printed only in developer mode: not here
  Result := TD3StaticFileFactory.CreateModelResolver(LManager, nil);
end;

end.
