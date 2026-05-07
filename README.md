## Exercise 1 — Collectible badge system (NFT track)
 
**Tags:** ERC721 · On-chain SVG · Intermediate
 
Build a contract where an admin can mint achievement badges to any address. Each badge has a category, a level (1–3), and a title. The SVG artwork must be generated fully on-chain and visually reflect the badge level.
 
### Core requirements
 
1. The contract must be `ERC721`. Tokens are non-transferable (soulbound) — override `transferFrom` and `safeTransferFrom` to revert.
2. Only an address with the `MINTER_ROLE` (use OpenZeppelin `AccessControl`, not `Ownable`) may call `mintBadge(address recipient, string category, uint8 level, string title)`.
3. Each token stores: `category`, `level` (must be 1, 2, or 3 — revert otherwise), `title`, and `mintedAt` timestamp.
4. `tokenURI` must return a fully on-chain base64-encoded JSON metadata string. No IPFS. The `image` field must itself be a base64-encoded SVG.
5. The SVG must visually differ by level: level 1 = a plain border, level 2 = a double border, level 3 = a distinct shape or fill treatment. Category and title must appear as text inside the SVG.
6. Write a `getBadgesByOwner(address owner)` view function that returns an array of all token IDs owned by that address.
7. Write Foundry tests covering: minting succeeds with correct role, minting reverts without role, level validation reverts, transfer revert, and `tokenURI` returns a non-empty string for a valid token.
 
### Stretch goals
 
- Add a `upgradeBadge(uint256 tokenId)` function that bumps level 1 → 2 or 2 → 3, callable only by the minter. The SVG must update accordingly.
- Emit a custom event `BadgeUpgraded(uint256 tokenId, uint8 newLevel)` and test that it fires with the correct args.
- Add a per-category cap: no more than 50 badges per category can ever be minted. Track this in a mapping.
 
---
