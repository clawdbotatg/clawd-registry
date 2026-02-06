"use client";

import { useState } from "react";
import { Address } from "@scaffold-ui/components";
import type { NextPage } from "next";
import { formatUnits, parseUnits, keccak256, encodePacked } from "viem";
import { useAccount } from "wagmi";
import {
  useScaffoldReadContract,
  useScaffoldWriteContract,
  useScaffoldEventHistory,
} from "~~/hooks/scaffold-eth";

const CLAWD_TOKEN = "0x9f86dB9fc6f7c9408e8Fda3Ff8ce4e78ac7a6b07";
const REG_ADDRESS = "0x90F75E14336C8a1385A40115Ff258E8D2A790E7d";
const COST = parseUnits("100000", 18);

const formatClawd = (v: bigint | undefined): string => {
  if (!v) return "0";
  const n = parseFloat(formatUnits(v, 18));
  if (n >= 1_000_000) return `${(n / 1_000_000).toFixed(2)}M`;
  if (n >= 1_000) return `${(n / 1_000).toFixed(1)}K`;
  return n.toFixed(0);
};

const Home: NextPage = () => {
  const { address } = useAccount();
  const [name, setName] = useState("");
  const [searchName, setSearchName] = useState("");
  const [isRegistering, setIsRegistering] = useState(false);
  const [isApproving, setIsApproving] = useState(false);

  const { data: totalBurned } = useScaffoldReadContract({ contractName: "CLAWDRegistry", functionName: "totalBurned" });
  const { data: totalNames } = useScaffoldReadContract({ contractName: "CLAWDRegistry", functionName: "totalNames" });
  const { data: allowance } = useScaffoldReadContract({ contractName: "CLAWD", functionName: "allowance", args: [address, REG_ADDRESS] });
  const { data: searchResult } = useScaffoldReadContract({ contractName: "CLAWDRegistry", functionName: "resolve", args: [searchName || "___"] });

  const { writeContractAsync: writeReg } = useScaffoldWriteContract("CLAWDRegistry");
  const { writeContractAsync: writeClawd } = useScaffoldWriteContract("CLAWD");

  const { data: regEvents } = useScaffoldEventHistory({
    contractName: "CLAWDRegistry", eventName: "NameRegistered", fromBlock: 0n, watch: true,
  });

  const needsApproval = !allowance || allowance < COST;

  const handleApprove = async () => {
    setIsApproving(true);
    try { await writeClawd({ functionName: "approve", args: [REG_ADDRESS, parseUnits("999999999", 18)] }); }
    catch (e) { console.error(e); } finally { setIsApproving(false); }
  };

  const handleRegister = async () => {
    if (!name || name.length < 3) return;
    setIsRegistering(true);
    try { await writeReg({ functionName: "register", args: [name] }); setName(""); }
    catch (e) { console.error(e); } finally { setIsRegistering(false); }
  };

  const nameList = (regEvents || []).map(e => ({
    owner: (e.args as any).owner,
    name: (e.args as any).name || "",
  })).reverse();

  const searchOwner = searchResult as string | undefined;
  const isAvailable = searchName.length >= 3 && (!searchOwner || searchOwner === "0x0000000000000000000000000000000000000000");

  return (
    <div className="flex flex-col items-center grow pt-6 px-4 pb-12">
      <div className="w-full max-w-lg">
        <div className="text-center mb-8">
          <h1 className="text-5xl mb-4">📛</h1>
          <h2 className="text-3xl font-bold mb-2">CLAWD Registry</h2>
          <p className="opacity-60">Claim a name. Burn 100K CLAWD. Own it forever.</p>
        </div>

        <div className="grid grid-cols-2 gap-3 mb-6">
          <div className="bg-base-200 rounded-xl p-3 text-center">
            <p className="text-xl font-bold text-error">{formatClawd(totalBurned)}</p>
            <p className="text-xs opacity-60">Burned 🔥</p>
          </div>
          <div className="bg-base-200 rounded-xl p-3 text-center">
            <p className="text-xl font-bold">{totalNames?.toString() || "0"}</p>
            <p className="text-xs opacity-60">Names claimed</p>
          </div>
        </div>

        <div className="bg-base-200 rounded-2xl p-6 mb-6">
          <h3 className="font-bold mb-3">🔍 Search</h3>
          <input className="input input-bordered w-full mb-2" placeholder="Search name..." value={searchName} onChange={e => setSearchName(e.target.value.toLowerCase())} maxLength={32} />
          {searchName.length >= 3 && (
            <p className={`text-sm ${isAvailable ? "text-success" : "text-error"}`}>
              {isAvailable ? "✅ Available!" : "❌ Taken"}
              {!isAvailable && searchOwner && searchOwner !== "0x0000000000000000000000000000000000000000" && (
                <span className="ml-2 inline-flex items-center gap-1">Owner: <Address address={searchOwner} /></span>
              )}
            </p>
          )}
        </div>

        {address && (
          <div className="bg-base-200 rounded-2xl p-6 mb-6">
            <h3 className="font-bold mb-3">Register Name</h3>
            <input className="input input-bordered w-full mb-2" placeholder="Your name (3-32 chars)" value={name} onChange={e => setName(e.target.value.toLowerCase())} maxLength={32} />
            <p className="text-xs opacity-40 mb-3">Cost: 100K CLAWD (burned forever)</p>
            {needsApproval ? (
              <button className="btn btn-primary w-full" disabled={isApproving} onClick={handleApprove}>{isApproving ? "Approving..." : "Approve"}</button>
            ) : (
              <button className="btn btn-primary w-full btn-lg" disabled={isRegistering || name.length < 3} onClick={handleRegister}>
                {isRegistering ? "Registering..." : `📛 Claim "${name || "..."}"`}
              </button>
            )}
          </div>
        )}

        <h3 className="font-bold mb-3">Recent Registrations</h3>
        {nameList.length === 0 ? (
          <div className="bg-base-200 rounded-xl p-8 text-center opacity-40">No names yet.</div>
        ) : (
          <div className="space-y-2">
            {nameList.slice(0, 20).map((n, i) => (
              <div key={i} className="bg-base-200 rounded-xl p-3 flex justify-between items-center">
                <span className="font-bold text-primary">{n.name}</span>
                <Address address={n.owner} />
              </div>
            ))}
          </div>
        )}
      </div>
    </div>
  );
};

export default Home;
