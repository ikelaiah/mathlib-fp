program NDArrayStorage;

{ Measure one broadcast, excluding input construction and the verification
  loop. Use a separate procedure call for each size to retire the result. }

{$mode objfpc}{$H+}{$J-}

uses
  SysUtils, BenchmarkAllocations, MathBase.SharedTypes, AlgebraLib.NDArrays;

procedure Measure(Samples: SizeInt);
var
  Trial, Sample, Channel: SizeInt;
  Values: TDoubleArray;
  A, B, Output: TDoubleNDArray;
  Bytes: PtrUInt;
begin
  A := TDoubleNDArray.FromValues([2,1,3], [1,2,3,4,5,6]);
  SetLength(Values, Samples);
  for Sample := 0 to Samples - 1 do Values[Sample] := Sample;
  B := TDoubleNDArray.FromValues([Samples,1], Values);

  BeginAllocationCount(True);
  try
    Output := A.Add(B);
  finally
    EndAllocationCount;
  end;
  if Output.ElementCount <> 6 * Samples then
    raise Exception.Create('Wrong output count');
  for Trial := 0 to 1 do
    for Sample := 0 to Samples - 1 do
      for Channel := 0 to 2 do
        if Output.ValueAt([Trial, Sample, Channel]) <>
            3 * Trial + Channel + 1 + Sample then
          raise Exception.Create('Broadcast result mismatch');

  Bytes := Output.ElementCount * SizeOf(Double);
  WriteLn('samples=', Samples, ' output_bytes=', Bytes,
    ' peak_extra_bytes=', PeakExtraBytes, ' calls=', AllocationCalls);
end;

begin
  Measure(1024);
  Measure(65536);
  Measure(262144);
end.
