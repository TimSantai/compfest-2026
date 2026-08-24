# Git Submodule Note

If you clone or pull this repository and notice that the `ai`, `golang`, or `frontend` folders are empty, it means the git submodules were not automatically downloaded.

To fix this and download all the code for the submodules, simply run the following command in the root of the project:

```bash
git submodule update --init --recursive
```

### Why?
Git does not automatically pull the contents of submodules by default. This command tells Git to initialize the submodules and pull their respective code into the folders.
