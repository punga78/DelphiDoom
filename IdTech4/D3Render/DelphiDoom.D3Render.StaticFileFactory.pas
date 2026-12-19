{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the factory of the static file models     }
{                                                                              }
{  The place that knows the concrete classes of the static models of the      }
{  files (.ase, .lwo, .ma) of the render world. Kept apart from                }
{  TD3RenderFactory: a caller of the world does not need the model manager of  }
{  Framework\Formati\Models.                                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later (it       }
{  links units derived from the Doom 3 GPL source code)                        }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.StaticFileFactory;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.IdLib.Core.Intf, DelphiDoom.Models.Manager.Intf, DelphiDoom.D3Render.ModelResolver.Intf;

type
  /// <summary>Makes the static models of the files for the render world</summary>
  TD3StaticFileFactory = class sealed
  public
    /// <summary>
    ///   The models of the <c>.ase</c>, <c>.lwo</c> and <c>.ma</c> names (idRenderModelStatic), for
    ///   <c>ID3RenderModelResolution.AddModelResolver</c> of a world, over a started model manager with the static
    ///   loaders; their surfaces get their triangles (the log of the warnings of the silhouette edges may be nil)
    /// </summary>
    class function CreateModelResolver(const AManager: IRenderModelManager; const ALog: IIdLibLog):
      ID3RenderModelResolver; static;
  end;

implementation

uses
  DelphiDoom.D3Render.ModelsSurfaceCleanup, DelphiDoom.D3Render.StaticFileModels;

{ TD3StaticFileFactory }

class function TD3StaticFileFactory.CreateModelResolver(const AManager: IRenderModelManager;
  const ALog: IIdLibLog): ID3RenderModelResolver;
begin
  Result := TD3StaticFileModelResolver.Create(AManager, TD3ModelsSurfaceCleanup.Create(ALog));
end;

end.
