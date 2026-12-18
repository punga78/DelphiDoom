{******************************************************************************}
{                                                                              }
{  DelphiDoom: AAS library - the one place that knows the classes              }
{                                                                              }
{  Written for this library. Based on the Quake III Arena GPL Source Code (id  }
{  Software). Copyright (C) 1999-2005 Id Software, Inc. Licensed under the GNU }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Aas.Factory;

interface

uses
  DelphiDoom.BotAi.Import.Intf, DelphiDoom.Aas.Intf, DelphiDoom.Aas.Route.Intf,
  DelphiDoom.Aas.Cluster.Intf;

type
  /// <summary>Makes the objects of the library; the rest of the code knows only the interfaces</summary>
  TAasFactory = class
  public
    /// <summary>
    ///   A reader of AAS files. The import gets the messages, the files give the bytes of a file,
    ///   the variables give sv_mapChecksum; ASwapBytes: the machine is big endian
    /// </summary>
    class function CreateReader(const AImport: IBotImport; const AFiles: IBotFileSource;
      const ALibVars: IBotLibVars; const ASwapBytes: Boolean = False): IAasReader; static;
    /// <summary>
    ///   A sampler for the file; AInitialized is aasworld.initialized (needed for the reachability index)
    /// </summary>
    class function CreateSampler(const AFile: IAasFile; const AImport: IBotImport;
      const AInitialized: Boolean = False): IAasSampler; static;
    /// <summary>A tracer for the file; the import gets the messages</summary>
    class function CreateTracer(const AFile: IAasFile; const AImport: IBotImport): IAasTracer; static;
    /// <summary>A face tester for the file; the import gets the messages</summary>
    class function CreateFaceTester(const AFile: IAasFile; const AImport: IBotImport): IAasFaceTester; static;
    /// <summary>A finder of the areas touched by a box on the file; the import gets the messages</summary>
    class function CreateBoxAreas(const AFile: IAasFile; const AImport: IBotImport): IAasBoxAreas; static;
    /// <summary>An area query on the file; the import gets the messages</summary>
    class function CreateAreaQuery(const AFile: IAasFile; const AImport: IBotImport): IAasAreaQuery; static;
    /// <summary>
    ///   The routing of the bots on a file (AAS_InitRouting): travel times, routes, route prediction and alternative
    ///   routes. The tracer gives the areas that the reachabilities go through. The memory may be nil; the developer
    ///   flag is bot_developer. A file that cannot be routed on is an EAasRouteException
    /// </summary>
    class function CreateRouter(const AFile: IAasFile; const AImport: IBotImport; const ATracer: IAasTracer;
      const AMemory: IAasRoutingMemory = nil; const ADeveloper: Boolean = False): IAasRouter; static;
    /// <summary>
    ///   AAS_InitClustering on a file that is loaded and can be changed (TAasFile). The variables give forceclustering
    ///   and forcereachability and may be nil. A file that cannot be clustered is an EAasClusterException
    /// </summary>
    class function CreateClusterInitializer(const AFile: IAasFile; const AImport: IBotImport;
      const ALibVars: IBotLibVars = nil): IAasClusterInitializer; static;
    /// <summary>AAS_Optimize on a file that is loaded and can be changed (TAasFile)</summary>
    class function CreateOptimizer(const AFile: IAasFile; const AImport: IBotImport): IAasOptimizer; static;
  end;

implementation

uses
  DelphiDoom.Aas.Reader, DelphiDoom.Aas.Sampler, DelphiDoom.Aas.Tracer, DelphiDoom.Aas.FaceTester,
  DelphiDoom.Aas.BoxAreas, DelphiDoom.Aas.AreaQuery, DelphiDoom.Aas.Route.Router,
  DelphiDoom.Aas.Cluster.Initializer, DelphiDoom.Aas.Optimize.Optimizer;

{ TAasFactory }

class function TAasFactory.CreateReader(const AImport: IBotImport; const AFiles: IBotFileSource;
  const ALibVars: IBotLibVars; const ASwapBytes: Boolean): IAasReader;
begin
  Result := TAasReader.Create(AImport, AFiles, ALibVars, ASwapBytes);
end;

class function TAasFactory.CreateSampler(const AFile: IAasFile; const AImport: IBotImport;
  const AInitialized: Boolean): IAasSampler;
begin
  Result := TAasSampler.Create(AFile, AImport, AInitialized);
end;

class function TAasFactory.CreateTracer(const AFile: IAasFile; const AImport: IBotImport): IAasTracer;
begin
  Result := TAasTracer.Create(AFile, AImport);
end;

class function TAasFactory.CreateFaceTester(const AFile: IAasFile; const AImport: IBotImport): IAasFaceTester;
begin
  Result := TAasFaceTester.Create(AFile, AImport);
end;

class function TAasFactory.CreateBoxAreas(const AFile: IAasFile; const AImport: IBotImport): IAasBoxAreas;
begin
  Result := TAasBoxAreas.Create(AFile, AImport);
end;

class function TAasFactory.CreateAreaQuery(const AFile: IAasFile; const AImport: IBotImport): IAasAreaQuery;
begin
  Result := TAasAreaQuery.Create(AFile, AImport);
end;

class function TAasFactory.CreateRouter(const AFile: IAasFile; const AImport: IBotImport; const ATracer: IAasTracer;
  const AMemory: IAasRoutingMemory; const ADeveloper: Boolean): IAasRouter;
begin
  Result := TAasRouter.Create(AFile, AImport, ATracer, AMemory, ADeveloper);
end;

class function TAasFactory.CreateClusterInitializer(const AFile: IAasFile; const AImport: IBotImport;
  const ALibVars: IBotLibVars): IAasClusterInitializer;
begin
  Result := TAasClusterInitializer.Create(AFile, AImport, ALibVars);
end;

class function TAasFactory.CreateOptimizer(const AFile: IAasFile; const AImport: IBotImport): IAasOptimizer;
begin
  Result := TAasOptimizer.Create(AFile, AImport);
end;

end.
