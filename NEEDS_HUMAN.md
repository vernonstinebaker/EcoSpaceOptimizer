# Needs Human Verification — EcoSpace Optimizer

Items that cannot be verified automatically on the iOS Simulator or without physical hardware/secrets:

1. **Physical LiDAR Room Scan (`ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh)`)**
   - Verify live room scanning, plane/mesh detection, progress overlay, and `Open in Studio` capture on a physical LiDAR-equipped iPhone (12 Pro+) or iPad Pro.
2. **Physical Camera Permission Prompt**
   - On a fresh physical device install, open the **Scan** tab and verify that iOS does **not** prompt until tapping **Enable Camera & Start Scan**, and verify the **Camera Access Denied** recovery flow after denying in Settings.
3. **Optional Gitea Push-Mirror Credential Check**
   - If the Gitea → GitHub push mirror for `vds/EcoSpaceOptimizer` requires a GitHub PAT with `repo` scope in Gitea Settings → Mirror, configure it once in Gitea (without printing or committing the token).
