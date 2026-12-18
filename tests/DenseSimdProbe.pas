unit DenseSimdProbe;

{$mode objfpc}{$H+}{$J-}

interface

{ Observed on the caller's row partition. Concurrent tests and worker
  threads must not overwrite each other's observation. }
threadvar
  DenseTestUsedSSE2: Boolean;

implementation

end.
