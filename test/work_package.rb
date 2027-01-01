# A work package for the test of the interface.
project = Project.find_by!(identifier: "demo-project")
project.enabled_module_names += ["automatio"]
work_package = project.work_packages.joins(:status, :type).find_by!(types: { name: "Task" }, statuses: { is_closed: false })
work_package.update_columns(subject: "Move the database server from PostgreSQL 16 to 18",
                            description: "PostgreSQL 16 from the Debian packages, 40 GB. Data checksums are off. The plan is pg_upgrade with --link.")
puts work_package.id
