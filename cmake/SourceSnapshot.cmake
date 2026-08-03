function(tauargus_write_source_snapshot source_dir output_file)
  # Tau-Argus may be copied into a release builder without its Git metadata.
  # Hash the source files themselves so the build can still prove that none of
  # them were added, removed, or rewritten. Known out-of-tree build locations
  # are excluded because they contain the outputs being tested.
  file(GLOB top_level_entries LIST_DIRECTORIES true
       "${source_dir}/*" "${source_dir}/.*")
  set(source_files "")
  foreach(entry IN LISTS top_level_entries)
    get_filename_component(entry_name "${entry}" NAME)
    if(entry_name STREQUAL "." OR entry_name STREQUAL ".." OR
       entry_name MATCHES "^(\\.git|\\.tauargus-build|_CPack_Packages|build|dist)$")
      continue()
    endif()
    if(IS_DIRECTORY "${entry}")
      file(GLOB_RECURSE nested_files LIST_DIRECTORIES false
           RELATIVE "${source_dir}" "${entry}/*" "${entry}/.*")
      list(APPEND source_files ${nested_files})
    else()
      file(RELATIVE_PATH relative_entry "${source_dir}" "${entry}")
      list(APPEND source_files "${relative_entry}")
    endif()
  endforeach()
  list(REMOVE_DUPLICATES source_files)
  list(SORT source_files)

  set(snapshot "")
  foreach(relative_file IN LISTS source_files)
    file(SHA256 "${source_dir}/${relative_file}" file_hash)
    string(APPEND snapshot "${file_hash}  ${relative_file}\n")
  endforeach()
  file(WRITE "${output_file}" "${snapshot}")
endfunction()
