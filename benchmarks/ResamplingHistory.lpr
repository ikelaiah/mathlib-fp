program ResamplingHistory;

{ Phase 2 storage comparison. At 1/512 the longest history contains
  16,384 samples. Count allocations during processing, excluding setup,
  input construction and flush. Compare equal numbers of blocks. }
{$mode objfpc}{$H+}{$J-}

uses
  SysUtils, Math, MathBase.SharedTypes, EngineeringLib.DSP,
  BenchmarkAllocations, ResamplingPrototype;

const
  BlockCount = 5000;

type
  TMeasurement = record
    Outputs: SizeInt;
    Checksum: Double;
    Calls, Elapsed: QWord;
  end;

function Measure(const X: TDoubleArray; UseRing: Boolean): TMeasurement;
var
  Prototype: TProbe;
  Stream: TPolyphaseResampler;
  Y: TDoubleArray;
  Start: QWord;
  I: Integer;
begin
  Prototype := TProbe.Create(1, 512);
  Stream := TPolyphaseResampler.Create(1, 512);
  Result := Default(TMeasurement);
  BeginAllocationCount;
  try
    Start := GetTickCount64;
    for I := 1 to BlockCount do
    begin
      if UseRing then Y := Stream.ProcessBlock(X)
      else Y := Prototype.Process(X);
      Inc(Result.Outputs, Length(Y));
      { Each block is shorter than 512 and emits at most one sample. }
      if Length(Y) > 0 then Result.Checksum := Result.Checksum + Y[0];
    end;
    Result.Elapsed := GetTickCount64 - Start;
  finally
    EndAllocationCount;
  end;
  Result.Calls := AllocationCalls;
end;

var
  X: TDoubleArray;
  Previous, Current: TMeasurement;
  I, N: Integer;
begin
  for N in [1, 16, 192] do
  begin
    SetLength(X, N);
    for I := 0 to High(X) do X[I] := Cos(0.1 * I);
    Previous := Measure(X, False);
    Current := Measure(X, True);
    if (Previous.Outputs <> Current.Outputs) or
       (Abs(Previous.Checksum - Current.Checksum) > 1e-11) then
      raise Exception.Create('History comparison changed the output.');
    WriteLn('block=', N, ' outputs=', Current.Outputs,
      ' calls=', Previous.Calls, '/', Current.Calls,
      ' ms=', Previous.Elapsed, '/', Current.Elapsed);
  end;
end.
