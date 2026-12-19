// To add a page: create <name>.html and add an entry here. "children" must match heading ids on that page.
window.RCM_NAV = [
    {
        title: 'Getting started',
        items: [
            { title: 'Overview', href: 'index.html' },
            {
                title: 'Installation',
                href: 'installation.html',
                children: [
                    { title: 'Building the installers', id: 'build' },
                    { title: 'Running an installer', id: 'run' },
                    { title: 'Using RCM', id: 'use' },
                    { title: 'Uninstalling', id: 'uninstall' },
                    { title: 'Build options', id: 'options' },
                    { title: 'Notes', id: 'notes' }
                ]
            }
        ]
    },
    {
        title: 'Modules',
        items: [
            {
                title: 'Target',
                href: 'target.html',
                children: [
                    { title: 'Conventions', id: 'conventions' },
                    { title: 'rcmConfigureProfile', id: 'rcmConfigureProfile' },
                    { title: 'rcmConfigureObject', id: 'rcmConfigureObject' },
                    { title: 'rcmAddLibrary', id: 'rcmAddLibrary' },
                    { title: 'rcmAddExecutable', id: 'rcmAddExecutable' },
                    { title: 'rcmAddTest', id: 'rcmAddTest' },
                    { title: 'Visibility reference', id: 'visibility' },
                    { title: 'Error handling', id: 'errors' },
                    { title: 'Known limitations', id: 'limitations' }
                ]
            },
            {
                title: 'CompilerOptions',
                href: 'compiler-options.html',
                children: [
                    { title: 'Overview', id: 'overview' },
                    { title: 'rcmGetCompilerOptions', id: 'rcmGetCompilerOptions' },
                    { title: 'rcmSetCompilerOptions', id: 'rcmSetCompilerOptions' },
                    { title: 'Compiler selection', id: 'selection' },
                    { title: 'Keywords', id: 'keywords' },
                    { title: 'Notes', id: 'notes' }
                ]
            },
            {
                title: 'BuildConfig',
                href: 'build-config.html',
                children: [
                    { title: 'Overview', id: 'overview' },
                    { title: 'Usage', id: 'usage' },
                    { title: 'rcmGenerateBuildInfo', id: 'rcmGenerateBuildInfo' },
                    { title: 'Generated macros', id: 'macros' },
                    { title: 'Custom macros', id: 'custom' },
                    { title: 'Notes', id: 'notes' }
                ]
            },
            {
                title: 'Embed',
                href: 'embed.html',
                children: [
                    { title: 'Overview', id: 'overview' },
                    { title: 'Usage', id: 'usage' },
                    { title: 'rcmEmbedFiles', id: 'rcmEmbedFiles' },
                    { title: 'Generated symbols', id: 'symbols' },
                    { title: 'Notes', id: 'notes' }
                ]
            },
            {
                title: 'GitGet',
                href: 'gitget.html',
                children: [
                    { title: 'Overview', id: 'overview' },
                    { title: 'Usage', id: 'usage' },
                    { title: 'rcmGitRepoGet', id: 'rcmGitRepoGet' },
                    { title: 'Notes', id: 'notes' }
                ]
            },
        ]
    },
    {
        title: 'Development',
        items: [
            {
                title: 'Testing & contributing',
                href: 'development.html',
                children: [
                    { title: 'Repository layout', id: 'layout' },
                    { title: 'Adding a module', id: 'adding-a-module' },
                    { title: 'Test framework', id: 'test-api' },
                    { title: 'Installer tests', id: 'installer-tests'},
                    { title: 'Running tests', id: 'running-tests' },
                    { title: 'Continuous integration', id: 'ci' },
                    { title: 'Contribution workflow', id: 'workflow'},
                    { title: 'Releasing', id: 'releasing'}
                ]
            }
        ]
    }
];