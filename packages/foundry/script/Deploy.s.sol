//SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;
import "./DeployHelpers.s.sol";
import { DeployCLAWDRegistry } from "./DeployCLAWDRegistry.s.sol";
contract DeployScript is ScaffoldETHDeploy {
  function run() external { DeployCLAWDRegistry d = new DeployCLAWDRegistry(); d.run(); }
}
